# NTF adult content module

This directory is the opt-in home for the adult/NSFW content that used to be
mixed into the NTF codebase. The default build reads only its master switch in
`config.dm` and does not compile any module code; the base TGUI does not load
anything from this directory.

The module exists so that the normal, non-adult game can be built, merged with
upstream TGMC, and reviewed without the adult systems in the tree's compile
path.

The scope boundary is deliberate: only fully pornographic or fetishistic NTF
additions belong here. Ordinary profanity, generic xenomorph reproductive
language, and merely suggestive upstream TGMC item flavour stay in the base.
The upstream rabbit-ears description for example was intentionally restored to
the base.

For the contributor workflow covering new items, map spawners, vending stock,
and loot integration, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Enabling and disabling

The master switch is in [`config.dm`](config.dm):

```dm
// #define NTF_NSFW
```

1. Uncomment `#define NTF_NSFW` to enable the module, or comment it out to
   disable it. The committed default is **disabled**.
2. If the module's TGUI sources changed, rebuild the module TGUI bundle (see
   below). A prebuilt bundle is kept under `modular_ntf_nsfw/tgui/public/` so
   normal use does not require a node build.
3. Recompile `tgmc.dme`.

The module is wired through `ntf_modular/zz_nsfw_bridge.dm`, kept as the last
include in `ntf_modular/include.dm`. The bridge sets a marker and includes
`modular_ntf_nsfw/config.dm` plus the real include list,
`ntf_modular/zz_nsfw_module_includes.dm`. That list compiles the module only
through the bridge and only when `NTF_NSFW` is defined. It lives outside the
module root and is wired from `ntf_modular/include.dm`, so include tooling cannot
slip it ahead of the base definitions; the old `modular_ntf_nsfw/include.dm` path
is now a harmless compatibility shim. This keeps `tgmc.dme` free of
module-specific includes and guarantees the module is compiled after every base
definition. Do not add `modular_ntf_nsfw` files or the bridge wiring as
top-level includes in `tgmc.dme`. When the define is off, the game runtime does
not define or call any module type.

## Building

The base TGUI and the module TGUI are separate builds.

Base TGUI (ordinary non-adult interfaces):

```powershell
cd tgui
node .yarn/releases/yarn-4.9.1.cjs tgui:build
```

Module TGUI (adds the adult interfaces, the adult chat filter, and the adult
job-name overlay):

```powershell
node modular_ntf_nsfw/tgui/build.cjs
```

The module build copies `modular_ntf_nsfw/tgui/interfaces/*.tsx`,
the adult `PlayerPreferences` overlays under
`modular_ntf_nsfw/tgui/overrides/PlayerPreferences/`, and
`modular_ntf_nsfw/tgui/panel/chat/constants.ts` into the normal TGUI source
folders for the duration of the build, builds into
`modular_ntf_nsfw/tgui/public/`, and then restores the base files. The resulting
bundles are served through module-side `/datum/asset/simple/tgui` and
`/datum/asset/simple/tgui_panel` overrides, so the base asset cache can never
serve the adult bundle.

The module build relies on the generic `TGUI_OUTPUT_DIR` and `TGUI_CACHE_DIR`
environment support in `tgui/rspack.config.cjs`. It uses a separate Rspack cache
directory and removes it before each build so an old base bundle cannot leak
into the module bundle.

`ntf_modular/zz_nsfw_module_includes.dm` is kept in a stable order:

1. `code/_DEFINES/sexcon.dm`
2. `code/_DEFINES/nsfw_defines.dm`
3. `code/_DEFINES/nsfw_types.dm`
4. `code/_DEFINES/sexcon_defines.dm`
5. every other module `.dm` file

If files are added or removed, update that include list in the same order. The
module type extensions depend on the first four define files being processed
before the rest of the module. Preserve the `#ifdef NTF_NSFW`,
`#ifdef NTF_NSFW_BRIDGE_INCLUDED`, and `#ifndef NTF_NSFW_INCLUDED` wrappers if
this list is regenerated. `modular_ntf_nsfw/include.dm` is only a compatibility
shim; do not put module includes back in it.

DM compile check:

```powershell
& 'C:\Program Files\BYOND\bin\dm.exe' tgmc.dme
```

The normal `BUILD.cmd` path also works; it uses the base TGUI build and the base
DM include. The module TGUI build must still be run separately when module TGUI
sources change (or the prebuilt bundle in the module is already up to date).

## Map content spawners

StrongDMM and other SpacemanDMM-based mapping tools skip the module because the
bridge removes it when `SPACEMAN_DMM` is defined. Raw NSFW-only types therefore
do not appear in the mapping list; use the base spawner entry for the pair.

Base maps use mapper-facing spawners for content whose adult version lives in
this module:

- Place an `/obj/effect/map_spawner/<pair>` subtype (for example
  `standing pole > stripper pole`). Never place the adult target type itself.
- A base spawner stores the safe fallback type path; the module's
  `map_spawner_targets.dm` stores the adult target path. On initialization the
  spawner resolves the adult path first with `text2path()`, falls back to the
  safe path when the module is not compiled, spawns the selected target, and
  deletes itself.
- The safe fallback shows the safe name and description. The adult target keeps
  its original adult in-game name, description and behaviour; only the spawner
  entry is shared between the two variants. Safe fallback types live in
  `code/game/objects/effects/map_spawner_safe_content.dm` and
  `map_spawner_safe_patches.dm`, with non-adult icon states copied to base
  asset files.
- The maps already use spawners for the former adult-only map objects, the
  items whose reagent/description values were patched, the vending-stock
  variants, and the leftover adult-named decals. The old
  `nsfw_map_content_data.dm` and `nsfw_map_injection.dm` files were removed.
- All NSFW-only facehugger variants have `hugger_*` spawner pairs. With the
  module on, ordinary facehuggers are the adult parent type: they can attach to
  the face, underwear or shirt slot, leave embryos up to the round's larva
  limit, and die. Latching huggers are children of that parent and stay
  attached. The safe base facehugger in `code/` stays mask-only for the default
  build.

To add a new pair, add the safe base type, define a spawner subtype with a
readable mapper name and `safe_type_path`, define the adult target and its
`nsfw_type_path` override in the module, then place the spawner in the map.
Keep the safe fallback name and description neutral; leave the adult target's
original name, description and behaviour intact.

## What lives in the module

- The adult-only jobs (`Squad Slut`, `SOM Squad Slut`, `Cult Offering`/CLF
  breeder, and `Stripper Colonist`), their outfits, spawn landmarks, per-mode
  availability, faction job-title lists, and the adult job-name JobPreferences
  overlay.
- The sex skill data and job-spawn skill restoration, including the Show Skills
  list, the sex skill on copied skills, and the adult campaign perk
  (`Morale Upkeep Training`).
- Adult skill integration beyond job spawning: sex-skill preservation in the base
  `modifyRating`, `modifyAllRatings`, and `setRating` helpers (with an optional
  trailing `sex` argument for module callers), the generic skillbook sex entry,
  and the neural station's extraction/imprint/console skill lists and milker
  restraints.
- Adult flavour text restored from the original base definitions: liaison and
  synthetic job descriptions, CLF/messiah/liaison spawn messages, colony
  survival announcements, the Morale Officer line, the hive-target stim text,
  and the Resurgentis/combat-robot species lore.
- Adult character data, genitals, the NPC genital randomiser, human adult body
  overlays, the NSFW profile-picture data and input field, the adult
  character-creator rows and naked/aroused preview modes, the Sex Preferences
  tab, and the xeno genital overlay and gender selection.
- The adult reagent examine text and xeno-reagent HUD icons, aphrotoxin smoke
  inhalation/contact effects, and the aphrotoxin entry in the chemical booster.
- The adult mountable medical-dispenser behavior (sex-boost healing, thrust
  animation, arousal feedback, and the original adult description and sounds).
- Adult xeno aphrotoxin integration, including the boiler glob lists and
  abilities, defiler reagents/particles/smoke, spitter gas selection, baneling
  smoke selection, trap gas handling, panther/xenohybrid reagent selection,
  acid wells and their shrike image list, and the adult ammo/spit type lists.
- Latching and advanced facehugger behaviour, adult facehugger attachment and
  impregnation logic on the parent facehugger type (with latching huggers as
  their children), the adult aphrotoxin facehugger caste/xeno/AI, the latching
  xeno facehugger defaults, carrier/maw/AI spawner selection entries, and the
  related xeno actions and global type lists.
- The former ERP "Pranksters" emergency-response event, its jobs, outfits, gear,
  radio key, skills, and supplies.
- Adult clothing, fetish/BDSM clothing, underwear items, hypnogoggles, the
  Aphrodite armor, adult furniture (including the quik-clap security bedroll),
  decals, posters, adult research samples, and the adult variants of the NTF/KN
  stealth suits.
- Restored adult item acquisition and compatibility hooks: the original
  product lists on the affected vending machines, adult engineer/synthetic
  loadout registry entries, the adult metal construction recipes, the security
  belt whitelist, security/military-police locker contents, artillery shell
  ammo lists and supply crates, modular-armor and grenade-launcher
  compatibility lists, the xeno research experiment target list, and
  destructive-analyzer research values. The global registries are populated at
  runtime before map atoms initialize so vendor inventories see them.
- The latching lay-egg action branch, including the advanced-hugger toggle and
  the latching hugger choice, is restored in the module. The latching-hugger
  mutation's adult trait handling, description and right-click toggle are
  restored as well, along with the medihugger cargo crate and the defiler
  reagent-selector's adult reagent description. The carrier's choose-hugger
  button uses the adult action sheet for the tricordrazine and aphrotoxin
  variants.
- The adult targets for the base map-content spawners: adult-only map object
  types (stasis chairs, latching facehuggers, adult clothing, kink/BDSM
  furniture, decals, and items), the adult reagent/description variants of
  patched map objects, and the adult vending-stock variant of the Ehrman
  weapons rack. Map files reference only base-safe spawner types; the module
  supplies the adult target path strings and target definitions.
- Adult round-end statistics and the mode-specific xeno larva-pregnancy limit are
  restored through module game-mode overrides.
- Aphrotoxin chemistry, smoke, ammo types, grenades, artillery shells, storage
  items, and adult xeno gas glob definitions.
- Adult emotes, species sound lists, adult speech/love spans, and the ERP chat
  filter.
- The adult TGUI interfaces (`MobInteraction`, `GenitalMenu`, `SexPrefs`), the
  PlayerPreferences overlays (adult job names, character-creator rows, preview
  modes, the Sex Preferences tab, and the NSFW profile picture field), and the
  module panel constant overlay for the adult chat filter.
- Dedicated adult icon and audio assets moved out of the base asset folders.

The base keeps the ordinary mechanics that those systems use: the shared radio
and faction framework, the shared clothing/underwear slot system, the generic
facehugger and xeno gameplay code, and the upstream TGMC content. The module
restores adult behaviour with same-type var blocks, same-type proc overrides,
`..()` calls, direct parent-type proc calls where a full replacement is needed,
and module-side runtime list initialization. Apart from the compile-time bridge
`ntf_modular/zz_nsfw_bridge.dm`, which wires in the module (the module include is
only active through that bridge), base code does not call adult module logic.
The one structural exception is `code/modules/mob/living/carbon/xenomorph/embryo.dm`,
which splits its existing growth-symptom and birth messages into three empty
`show_symptoms`/`show_burst_start`/`show_burst` hook procs so the module can
supply preference-aware text without putting adult strings in the base.

Neutral radio/faction names (`Pranksters`) and the shared "erp" job-icon key
remain in the base so the optional ERP event can use the ordinary radio and
minimap systems. They are not adult-only mechanics. The two adult job spawn
markers (`squadslut` and `clf/breeder`) remain in base maps as neutral,
job-less map placeholders so the base maps stay valid; the module attaches the
adult jobs to them. The base server name in `config/config.txt` is operator
configuration, not game code; change it as well if the server itself should not
advertise adult content.

## Content boundary and known gaps

This pass moves the adult mechanics and content into the module and restores
the adult character-setup UI. It does not attempt to split every shared sprite
sheet. The remaining differences are:

- Some dedicated adult icon and audio files were moved into this directory. Some
  adult sprite states still live in shared DMI files (for example, shared
  underwear, body, xeno, and HUD sheets) because those files are also used by
  ordinary base content. There are no base code references to the removed adult
  types, but unused states may still exist in shared sheets.
- Ordinary and fashion underwear that is not explicitly fetish content stays in
  the base wardrobe. The explicitly fetish/BDSM items were moved. Upstream TGMC
  joke items (for example the `sexy-clown`/`sexy-mime` outfits and the "Pussy
  Wagon" janicart), the rabbit-ears description, and ordinary swearing were left
  alone because they are upstream content or general profanity, not NTF
  adult-only mechanics. Merely suggestive item descriptions such as the garrison
  cap, loadout holopad, mankini, and facehugger, plus the profane VSD
  combat-escort skill comment, were restored to the base after the initial pass.
- The global `getSkills()`/`getSkillsType()` caches in the base still key only on
  the base skill values. The module preserves and can edit the sex skill through
  job assignment, skill copying, the type-level rating helpers, the skillbook,
  the Show Skills list, and the neural station, but direct calls to those global
  constructors (and cached skill tags) do not include the adult sex skill.

The core adult gameplay content is present in the module, and the base compiles
and runs with the module disabled. The remaining differences above are shared
asset or base-cache details, not hidden adult definitions in the base.

## Upstream notes

- Keep `NTF_NSFW` commented out in the default branch.
- The base-side changes are removals of adult-only definitions and explicit
  flavour, cleaned base maps with no module-only objects or adult map vars,
  the mapper-facing spawner/safe-fallback map content layer described above,
  neutral `Pranksters` radio/faction naming, neutral job-spawn placeholders,
  the generic TGUI output/cache environment support, and a generic
  paygrade-label extension list (`GLOB.paygrade_overrides`) consumed by
  `get_paygrades()`. The module fills that list; the base does not call into a
  module proc.
- Maps use mapper-facing `/obj/effect/map_spawner/<pair>` subtypes, never adult
  target type paths. Each base spawner stores its safe fallback path; the
  module's `map_spawner_targets.dm` adds the adult target path. `Initialize()`
  resolves the selected path with `text2path()`, spawns the target, and deletes
  itself, preferring the adult target when the module is compiled. To add a new
  pair, define a safe base type, a spawner subtype with its safe path, an adult
  target and path override in the module, and then place the spawner instead of
  the target. Don't reintroduce module-only types or adult map variables into
  base maps.
- The old map-content restoration table and `/datum/parsed_map/load` override
  have been removed; the safe half of the spawner pairs (`map_spawner*.dm` and
  the extracted safe icon states) is part of the base. If the module folder is
  excluded, maps still resolve to those safe fallbacks.
- The module folder can be excluded from an upstream TGMC branch. If it is
  excluded, also remove `ntf_modular/zz_nsfw_bridge.dm`,
  `ntf_modular/zz_nsfw_module_includes.dm`, and the bridge's include entry at the
  end of `ntf_modular/include.dm`, then drop the module build script and module
  README section. `tgmc.dme` has no module-specific includes. The remaining base
  diff is then the non-adult cleanup.
- The base TGUI PlayerPreferences UI no longer contains adult genital rows or
  adult-only tabs. The module bundle overlays the affected PlayerPreferences
  files and includes the adult standalone interfaces, the adult
  character-creator data and preview modes, the Sex Preferences tab, the NSFW
  profile picture field, and the chat filter overlay.
- The base and module compile with `NTF_NSFW` off and on respectively. The
  module's `config.dm`, DM sources, TGUI bundle, and the NTF bridge plus its
  include list are the only things needed for the adult variant.

## Rivermist ERP port

This branch ports the adult mechanics, consent preferences, horny AI, and erotic
leech system from
[`sheetofseaweed/Rivermist-Hollow-Vanderlin`](https://github.com/sheetofseaweed/Rivermist-Hollow-Vanderlin)
(main at `f29ba79da11595a6ba9e73cf514e9630f71dcffb`) onto NTF's existing sexcon
and hostile-animal AI. Adult content and logic live inside `modular_ntf_nsfw/`;
outside the module, this branch touches only the existing bridge include list
(`ntf_modular/zz_nsfw_module_includes.dm`) and the small `embryo.dm` hook split
described above.

### Preferences

- The ERP preference framework from the reference (`/datum/erp_preference`,
  boolean and bitflag preferences, cached mob helpers, savefile persistence) is
  ported into `code/datums/sex_preferences/`, `code/modules/client/erp_preferences.dm`,
  and `code/modules/mob/living/erp_preferences.dm`.
- The **Sex Preferences** window and the PlayerPreferences "Sex Preferences" tab
  show the full reference preference set plus a **Kinks** tab:
  - General: Gender Bender, Horny Leeches, Forced Lactation, Fluid Potions,
    Heat Cycles, Belly Inflation, Always Show NSFW Flavor, Allow ERP While
    Disconnected, Reach Under My Armor, Status Follows Examine, and
    Auto-Clench In Combat Mode.
  - Mobs: Allow mob oviposition, Hatchlings may hatch inside me, Allow mob
    breeding, Out-of-scope horny mobs disarm, Horny AI Preferences (allow
    male/female mobs), and all 16 reference horny mob families plus NTF's
    separate Aquatic family.
  - Antagonists: Lust Magic Targetable, Enthrallable, Antag Pregnancy, Fatal
    Drain, and the Gnoll/Werewolf/Succubus mark preferences.
  - Kinks: all 12 reference kinks (Bondage, Domination, Gentle Touch,
    Onomatopoeia, Praise, Public Risk, Roleplay, Rough Play, Sensory Play,
    Submission, Teasing, Visual Effects) with enabled, intensity 1-5 and
    private notes; per-character kinks are stored inside `erp_preferences`,
    persist with the normal savefile, and are exposed through
    `mob.has_kink()`/the kink metadata lookups used by actions.
  - **Onomatopoeia** and **Visual Effects** drive feedback on sex, masturbation,
    toy and NPC actions ("Plap!" and heart balloons, throttled once per second
    per controller). NTF has no heart temp-visual asset, so Visual Effects uses
    the existing balloon feedback rather than a sprite.
- Legacy `sex_pref_flags` and HUD icons still work unchanged. The reference
  edit-lock (lobby/grace/chapel) is not required on NTF; preferences can be
  changed at any time and are saved with the normal preferences savefile.

### Sexcon mechanics

- Orgasm progress, edging, and clench/counterplay were adapted from the
  reference arousal component and counterplay code:
  - Climax can trigger from orgasm progress (`100`) as well as the legacy arousal
    thresholds, while still honouring the legacy action checks and cooldowns.
  - `Auto-Clench In Combat Mode` makes a target in NTF's combat intent
    (`a_intent == INTENT_HARM`) resist incoming acts, spending stamina and
    possibly interrupting the actor. `Resist` also performs a manual clench
    when an act is incoming. A clench muffles pleasure, pain, and climax
    pressure and can throw the actor out of rhythm.
  - Arousal changes pain readiness and builds edging; the Mob Interaction window
    now shows Your/Their Climax, Edging, and clench status bars.
  - Leeches and other external stimulation use `stimulate_from_leech()`.
- New actions ported to the old `/datum/sex_action` API live under
  `code/datums/sexcon/sex_actions/ported/`: Make out, Lick/Nibble/Rub ears,
  Spank butt, Breast/Pussy/Ball slapping (partner and self), Clit rubbing
  (partner/self), Play with labia (partner/self), Worship their tip, Foot-rub
  pussy, Foot-grind pussy, Ride feet, self/partner nipple rubbing, Tear
  stockings (swaps worn NTF socks for their ripped variants, now including
  plain ankle and short socks with colour carry-over; leggings/fishnets without
  a ripped variant are still rejected), and Feather tickle (uses a normal
  feather item on the zone selected with the target selector; a Feather Bundle
  is available from the Supplies cargo group and the test crate). Feather
  tickling now applies a conservative limb/head clothing model: ordinary
  uniforms/suits cover arms/legs, revealing gear with CHEST|GROIN flags does
  not, headgear covers the head, COVERMOUTH masks/headgear cover the mouth,
  gloves cover hands and shoes cover feet.
- NPC-only actions used by the horny AI live under
  `code/datums/sexcon/sex_actions/npc/` and are hidden from the player menu.
  Beyond the original six acts, the AI can now pick NPC facesitting, anal
  riding, and Suck/Squeeze breasts (the latter gated on target breasts plus
  the Forced Lactation preference; NTF has no per-organ milk reagent, so they
  are flavour/arousal acts, and Milk-into-container is omitted). The reference
  **Lap** (spider-lap) is also in the NPC pool when the target has lappable
  fluid/wetness, and Hidden **Squirm** is used for held occupants.

### Multi-participant scenes

- `code/datums/sexcon/scene/` adds a module-only scene layer on top of NTF's
  existing action singletons and controller loop (the old action API is kept;
  the reference's incompatible `/datum/sex_action` base is not imported).
- Controllers lazily join a shared `/datum/sex_scene` for their current
  user/target pair, register a runtime action wrapper with role/slot metadata,
  and leave on stop/cleanup. Self-actions and failed merges continue standalone.
- The pattern engine recognises **Airtight**, **Double Penetration** and
  **Spitroast** from the current actions. Maximal patterns supersede their
  subsets, existing actors keep their roles over late joiners, and removing a
  participant falls back to the next valid pattern or splits the scene.
- Active patterns apply focus/participant pleasure and climax multipliers and
  announce pattern start/end/climax through `COMSIG_SEX_SCENE_*`. Airtight, DP
  and spit-roast patterns also apply their focus/participant stress events when
  a participant climaxes (see the stress section below).
- The Mob Interaction window shows scene participants and active patterns and
  lets the user select another participant. Scene membership is optional and
  pruned once the window closes or the controller idles.

### Body and organ adapter

- `code/datums/sexcon/body/` provides a lightweight, lazy `/datum/nsfw_body` per
  human, with one `/datum/nsfw_organ` for each genital/orifice slot (penis,
  testicles, vagina, womb, anus, breasts, nipples, belly, butt). It mirrors
  NTF's existing human genital vars, sizes, states and exposure instead of
  replacing NTF's organ/surgery system.
- Organs carry adapter-only fluid volumes and wetness, production rates,
  capacity, pregnancy/egg fields and penis/belly metadata for later systems.
  Fluids use reagent type paths (cum, girlcum, human milk) rather than a real
  per-organ reagent holder.
- Zone helpers map the slot tokens to NTF clothing/underwear/armor exposure,
  including `allow_reach_under_armor`, so later actions and storage can check
  access consistently. The adapter does not add surgical organ removal,
  transplanting, or bodypart damage.
- The anus has a module-only presence/exposure model (`body/anus_exposure.dm`):
  auto mode follows the butt and its clothing as before, while the IC **Cycle
  Anus Exposure** verb cycles auto → exposed → hidden. Exposed makes the anus
  present even without a selected butt, so custom anus actions and body-adapter
  fluid/storage checks no longer depend on butt existence alone.

### Body storage and toy actions

- `code/datums/sexcon/body/nsfw_storage.dm` adds simplified per-hole item
  storage on top of the body adapter for the vagina, anus and cleavage:
  outer/inner/deep layers, count and bulk caps that scale with organ size,
  fit checks based on NTF `w_class` plus reagent volume, forbidden-item checks
  (weapons/ammo/explosives), nullspace storage ownership, cleanup on item
  deletion, and drop-to-turf on owner death/deletion or body cleanup. Stored
  fluids and wetness mirror the organ adapter and can be drained/expelled.
- Actions under `code/datums/sexcon/sex_actions/ported/storage/` cover:
  Stuff/Empty/Deep-empty pussy and ass, Stuff/Empty cleavage, Drain pussy/ass
  (40% of held fluid into a refillable container/bucket/floor), Toy-fuck
  pussy/ass (self), Toy pussy/ass (other), and self Collect fluids. Toy actions
  accept any held item of normal weight or smaller and can spill reagent
  containers at speed-dependent odds.
- Simplifications: no gape/stretch/grip/slip rolls, no action for the outer
  layer, deep-empty pushes to the floor and costs stamina, and Collect fluids
  is self-only (the existing Forcibly milk actions cover partner collection).

### Custom actions

- `code/datums/sexcon/custom/` ports Rivermist's player-authored actions as
  normal, sanitized roleplay actions under `nsfw_custom_*` typepaths:
  `custom_actions.dm` (templates, data, sanitizers, persistence helpers),
  `custom_action_editor.dm` (preferences draft/editor backend) and
  `custom_action_runtime.dm` (runtime action and controller resolver).
- The **Custom Actions** tab in SexPrefs lists seven templates (Partner
  Action, Solo Action, Hand Play, Oral Play, Body Play, Penetration, Foot
  Play) and lets a player create, edit, reset or delete up to 32 actions.
  Fields cover scope, required user/target parts, timing/stamina, user and
  target arousal/pain/orgasm, start/tick/finish/climax messages, sound kind
  and climax locations. Actions are stored per preferences in
  `erp_preferences["custom_actions"]` and persist through the normal prefs
  load/save path.
- Runtime refs use the form `custom:<id>` and are resolved by the controller
  against the acting user's own saved actions; nothing is added to
  `GLOB.sex_actions` and custom actions cannot collide with base action
  typepaths. Saved actions appear in the Mob Interaction panel for their
  owner, with the same enabled/active states as normal actions.
- Safety/normal-content limits: names 64 chars, messages 400 chars, action
  time 0.5–10 s, stamina and arousal/pain/orgasm values clamped 0–10; text is
  HTML-decoded/stripped and re-encoded; sounds are limited to 13 named kinds
  mapped to existing module/base clips; only whitelisted editor fields can be
  set, only the owner can edit, and no arbitrary proc/asset paths are
  accepted. Custom actions contribute oral/penetration scene metadata when
  their parts match.
- Immediate-use behaviour: custom active/passive **climax messages and
  locations** are wired when the action triggers a climax. Inside → `cum_into`
  the partner, Oral → into the partner's mouth, On body → spill onto the
  partner (with fluid/reagent/decal), On self → self decal; drain,
  `after_ejaculation`, aftermath, scene-climax and knot hooks still run.
- `gags_user`/`gags_target` now occupy the relevant mouth through the module
  mouth-lock system (mouth slot/flag), applying a Gagged alert and `TRAIT_MUTE`;
  mouth-using actions are blocked while another source occupies/COVERMOUTH-covers
  the mouth. The anus part uses the separate anus presence/exposure model.
- The **Custom Actions** tab now includes text **Import / Export**: export text
  is a JSON block of this character's saved actions; import parses a wrapper or
  bare action list, strips/normalizes every field, assigns fresh IDs, respects
  the 32-action cap, and rolls back on save failure. Malformed/oversized text
  is rejected before `json_decode`.
- Remaining custom-action limits: actions live in `erp_preferences` (NTF has no
  save manager), there is no per-slot migration UI, and custom actions still do
  not create real surgical organs.

### Horny (lewd) AI

- `code/datums/horny_ai/` implements a consent-aware controller for existing
  NTF hostile animals: space bears, space carp, and goats, with per-subtype
  profiles for Hudson, snow and Russian bears, megacarps and cayenne carps.
- Target selection requires a living, cliented human who enabled both the
  attacker's gender tag (Horny AI Preferences) and its family (Wild Beasts or
  Aquatic), is not in combat intent, and is not claimed by another hunter.
- When no valid target exists the normal hostile AI runs unchanged. While a
  target is consenting/engaged or recently sated, the animal does not maul them;
  nonmatching players protected by "Out-of-scope horny mobs disarm" are spared
  (nonlethal handling is a safe no-attack guard rather than a full subdue
  system). Harm intent is never spared, so fighting back always works.
- Hunting is tick-based and non-blocking: the animal may circle, pounce and
  bear the target down, knock weapons out of their hands, spend a short prep
  step stripping clothing, call same-family pack members (who shadow and take
  over if the leader sates or aborts), and enrage, flee or abort when hurt.
  All steps remain consent-gated and fall back to base hostile AI.
- The AI approaches, telegraphs, starts an NPC action through the target's
  sexcon, stops on target/host damage, death, range/z loss, consent revocation,
  or combat intent, and releases its claim on deletion.
- Remaining AI gaps: the reference's grab/restraint ladder, knots, silk/web,
  spawn/oviposition acts, portal/scene-pattern targeting and its other mob
  families have no NTF equivalents; pack supporters shadow rather than
  co-acting because NTF's sexcon controller is single-actor. Anal riding,
  facesitting and breast acts are in the act pool. The ported **Lap** action
  (reference spider-lap) is added to the horny AI act pool whenever the target
  has lappable fluid/wetness; NTF has no spider family mobs, so it is available
  to existing horny animals rather than a new spider mob. Knot status effects
  are ported for knotted actions/climaxes (see below); the reference's full AI
  knot-tie behaviour and oviposition NPC acts are not driven by the AI.

### Erotic leeches

- `code/game/objects/items/erotic_leeches.dm`,
  `code/modules/mob/living/carbon/human/leech_attachment.dm`, and
  `code/modules/reagents/chemistry/leech_reagents.dm` port the plain, parasite,
  wild-spawner and accursed leeches plus six erotic variants: rose/basic,
  velvet, aphrodisiac, milky, burrowing, and condom.
- Leeches are placed by clicking an exposed chest/groin spot on a human, select
  a free slot, and attach after a delay. Erotic leeches require the target's
  **Horny Leeches** preference; milky requires Forced Lactation; burrowing egg
  laying requires oviposition and breeding, and `allow_inside_hatching` decides
  whether the egg is kept in the host or laid on the floor. The aphrodisiac
  variant uses the ported mild reagent and honours the legacy Aphrodisiacs
  preference.
- Attached leeches tick every 10 seconds, stimulate the host through sexcon,
  can be removed with the IC **Remove Attached Leeches** verb, and detach when
  the host dies, revokes consent, loses exposure/anatomy, or the leech fills
  (velvet leeches do not auto-detach from fullness).
- Deeper behaviours are adapted from the reference: leeches drain available
  host fluids/milk into themselves; the condom leech intercepts climax-fluid
  signals instead of ticking; burrowing leeches can retain eggs in the host,
  and those eggs hatch inside (or drop out if consent/death intervenes);
  aphrodisiac and milky leeches top up/consume their reagents; the wild
  spawner rolls erotic variants only for hosts who enabled Horny Leeches.
  Reference organ-level migration and body-storage layers are represented by
  direct intimate-slot placement on NTF's anatomy.
- Leech variants are available from the **Medical** supply group
  (`/datum/supply_packs/medical/leech_*`) and from the NSFW test crate. The test
  crate also has **Deploy Horny Test Mobs** for bears, carp, and goats.

### Stress, aftermath and kink stress

- `code/datums/sexcon/stress/` ports a module-only stress system:
  namespaced `/datum/nsfw_stress_event` events (climax quality, public thrill,
  Airtight/DP/spit-roast focus/participant, afterglow, spent loins, worn out,
  cum-brained, orgasm-broken, edging overstimulation, loin ache/good ache),
  per-mob stress with timers/stacks, announcements, and four tier alerts.
  The reference thresholds (very good ≤ −4 … very bad ≥ 5) are kept; NTF has
  no Roguetown attributes/dicerolls/actionspeed/HUD stressies, so no stat or
  HUD hook is invented.
- **Kink stress**: Public Risk's `on_process()` is actually driven every ~2s
  from `process_sexcon()` via the KINK_PROCESS kink hook, respecting enabled
  state/intensity; it adds public_thrill and its arousal nudge when a
  nonparticipant sees the sex or the area is outside. Scene patterns apply
  their stress events at climax; climax quality is selected from partner,
  edging/arousal, pattern, rough/gentle kinks and recent pain.
- **Aftermath**: weariness (tender → spent loins → worn out) and undoing
  (reeling → cum-brained → orgasm-broken) ladders track strain with rapid-repeat
  bonuses, decay/rest (lying/sleeping) multipliers, aftercare easing, status
  alerts/onset lines, arousal/act-line multipliers, rough marks
  (bow-legged/aching hips/weak-kneed/raw nerves/cowed/ridden hard) and edging
  overstimulation. The reference `come_undone` ERP preference is ported as
  **Come Undone Easily** and can be toggled from the Mob Interaction panel.
- Harsh climaxes come from extreme force/speed when setting the pace, combat
  intent, hostile AI bodies, or the Come Undone preference. NTF lacks
  stats/phobias/nymphomania/lovefiend/haze/weak-heart systems; those branches
  are represented by the Rough Play predicate or skipped (documented above).
- The Mob Interaction panel shows compact own/target Stress and aftermath bars;
  all state expires through the normal controller tick and cleans up on
  controller destruction/full heal. No base stress/HUD code is touched.

### Partner notes, sex locks and mouth locks

- **Partner notes** (`code/datums/sexcon/notes/partner_notes.dm`) replace the
  reference `save_manager` with the character's existing
  `erp_preferences["partner_notes"]` store (target ckey → title → content,
  created/modified). Notes are plain text (React escapes them), length-bounded,
  capped per target, and saved through the normal preferences path; the Mob
  Interaction panel shows your notes about the target, add/edit/delete controls,
  and the target's self-notes when their prefs are available. There is no
  separate save manager; NTF's native prefs already provide per-character
  persistence.
- **Sex locks** (`code/datums/sexcon/locks/sex_locks.dm`) are a module-only
  resource-claim registry. Starting an action reserves the body slots derived
  from its scene metadata/requirements (penis/vagina/anus/mouth/breasts/
  testicles/hands/feet as applicable), its hole token, and the active hand for
  held/storage actions. Other controllers/actions cannot claim the same
  host+slot; the menu shows a lock reason, and locks release on stop, action
  failure, controller destruction or explicit cleanup. This is an action-level
  lock (like the reference), not a base item-drop/equipment lock.
- **Mouth locks/gags** (`code/datums/sexcon/gags/mouth_lock.dm`) add per-mob gag
  sources, a Gagged alert and `TRAIT_MUTE`, plus `COVERMOUTH` mask/headwear
  checks. Actions whose metadata uses a mouth — and custom actions with
  `gags_user`/`gags_target` — occupy that mouth for their runtime. New actions
  needing an already-gagged/covered mouth are blocked with a preflight reason;
  the owning controller's own gags are ignored in loop checks.

### Held mobs and bellyriding

- **Held mobs** (`code/game/objects/items/nsfw_mob_holder.dm`,
  `code/datums/sexcon/held_mob/`, `sex_actions/ported/held_mob/`): the IC
  **Scoop Up Mob** verb picks up an adjacent, unrestrained living mob of equal
  or smaller `mob_size` after a 2s wind-up; the holder carries them in a hand,
  opens the ERP panel on `attack_self`, releases on drop/Destroy/death/resist/
  movement, and never leaves the occupant in nullspace. **Held anal** and
  **Held vaginal** use the active holder, NTF anatomy, size-mismatch pain and
  normal climax/fluid bookkeeping; the held occupant gets **Squirm**/the **Squirm
  in Grip** verb, stamina drain and a chance to break the carrier's rhythm.
- **Bellyriding** (`code/datums/sexcon/bellyriding/`,
  `sex_actions/ported/bellyriding/`): the existing gear harness attaches a
  module component while worn in the uniform slot. A restrained (handcuffed)
  victim of equal/smaller size can be buckled onto the wearer (after the
  handcuff/size/consent-guard checks) via drag-drop or the harness interaction;
  the victim is buckled, held in place and pulled along, and the wearer's steps
  drive automatic Grind/Frot/Anal/Vaginal acts. **Bellyriding Grind/Frot/Anal/
  Vaginal** are also selectable while linked; unbuckle, victim resist/death,
  wearer death/cleanup and harness removal all detach and restore state.
  NTF has no legcuffs, taur/lower-passenger transforms or shield redirects, so
  the port uses handcuffs/restraint, simple offset visuals and normal buckling.

### Self-oral, head-guided oral, knot status effects and spider lap

- **Self-oral** (`sex_actions/ported/self_oral_head.dm`): Self-blowjob,
  Self-cunnilingus, Self-rimjob and Self-suckle let a flexible character reach
  their own anatomy; no severed head item is required.
- **Head-guided oral**: Head blowjob, Head cunnilingus and Thigh-tuck head have
  the actor hold/guide the partner's head to the actor's genitals; the partner
  performs the oral act. These adapt the reference's dullahan held-head actions
  without adding/removing bodyparts.
- **Knot status effects** (`code/datums/sexcon/knot/knot_system.dm`): **Knot
  Tied**, **Knotted** and **Knotted Stupid** statuses with the ported alert
  icons, movement slowdown, drag/tug movement handling, release/work-free
  verbs, and recipient resist. Knot actions/generic vaginal/anal climaxes with
  a knotted penis tie the pair; extreme force or the Rough kink can apply
  Knotted Stupid. The reference patron/nymphomania/STATKEY details are adapted
  (no patrons/stats in NTF); statuses clean up on release, death, deletion or
  controller cleanup.
- **Spider lap** (`sex_actions/npc/npc_spider_lap.dm`) is a hidden NPC **Lap**
  action: it picks the target's wettest lappable fluid store (vagina,
  testicles or anus), laps up to 2 units, applies oral arousal and is added to
  the horny AI pool when the target has lappable fluid. NTF has no spider
  family mobs or honey-nest production, so no new spider mob or honey system
  was added.

### Organ system note

NTF's limb/internal-organ model is not replaced with Vanderlin's
filling-organ/body-storage system. The leech and fluid code is adapted to NTF's
existing human anatomy and reagent holder, and the preference
`allow_reach_under_armor` is wired into `sexcon_part_exposed()`. This keeps the
port modular and avoids rewriting TGMC surgery/anatomy. Kinks, scenes, stress/
aftermath, a lightweight body/organ adapter (including a separate anus presence/
exposure model), and simplified item/fluid storage are covered without touching
surgery. Real surgical organ removal/transplanting and the full reference
body-storage signal stack/gape-stretch-rolls remain unported architecture, not
missing actions; see below.

### Normal-content and conflict notes

- New content is normal adult roleplay content: the horny AI remains strictly
  consent-gated and nonlethal-sparing; custom actions are player-authored,
  length/clamp-limited, HTML-stripped, sound-whitelisted and owner-only.
  Reference systems that need NTF-absent base architecture were adapted or
  left out rather than forced in: dullahan severed heads became flexible self-
  oral and partner head-guided actions; bellyriding uses handcuffs/restraint
  and NTF buckling; knot status effects use NTF status effects/movespeed; stress
  and aftermath use module-only stress/status tracks. Remote mage-hand contexts,
  non-NTF mob families, full oviposition pregnancy organs, real surgical organ
  slots and the full reference body-storage signal stack remain out (see
  below).
- Kink/stress audit: the reference actions only consume Onomatopoeia and
  Visual Effects, and both are wired (NTF has no heart temp-visual asset, so
  Visual Effects uses balloon feedback). Public Risk's reference process hook is
  now wired through the KINK_PROCESS controller hook and actually runs; stress,
  aftermath and kink stress are module-only systems built for this port.
- New typepaths are namespaced (`nsfw_custom_*`, `nsfw_*`, ported action
  subtypes) and were checked against base/NTF definitions; no base typepaths
  were repurposed. Custom action refs use `custom:<id>` and never enter
  `GLOB.sex_actions`.
- Outside `modular_ntf_nsfw/`, the only files changed by this work are the
  bridge include list and the three empty `embryo.dm` message hooks; the
  pre-existing mech working-tree edits were never touched or committed.

### Remaining reference-only systems

These Rivermist features are deliberately not ported because NTF has no
equivalent base system, asset or mob, or because porting them would conflict
with NTF's existing systems:

- Remote contexts (mage hand and similar remote-action plumbing). The
  reference's dullahan severed-head actions are covered by the adapted
  self-oral/head-guided actions, not by adding bodypart severing.
- Oviposition NPC acts and the full pregnancy/oviposition organ system
  (including reference egg/laying interactions beyond the ported leech/egg
  behavior). Spider-lap is in as the generic NPC **Lap** action; full
  spider-family AI/knot-tie behavior is not.
- Real surgical organ slots, transplantable genital organs, and the full
  reference body-storage signal stack (surgical insertion/removal,
  gape/stretch/grip/slip rolls, outer-layer actions). The body adapter and
  layered storage are deliberate module-only mirror/simplifications: they
  preserve NTF anatomy and avoid rewriting TGMC surgery. A separate anus
  presence/exposure model was added so anus checks are no longer just butt
  existence.
- Other reference mob families (trolls, fae, elementals, lamias, etc.) that do
  not exist in NTF. The expanded horny-mob preference flags are stored for
  future/other content, while the AI currently uses Wild Beasts and Aquatic.
  NTF has no spider family, so **Lap** is offered to existing horny animals when
  the target has lappable fluid instead of adding a new spider mob.
- The reference `save_manager` is not ported: partner notes and custom actions
  use NTF's native per-character `erp_preferences` load/save path. Reference
  Roguetown systems that NTF lacks (STATKEY/effectedstats, dice rolls, action
  speed, stress HUD, phobias, nymphomania/lovefiend, haze/weak-heart traits,
  patrons) are not implemented; stress/aftermath/knot behavior is adapted to
  NTF status effects/movespeed and Rough Play.
- The base build with `NTF_NSFW` off still has the 30 pre-existing adult-type
  references in `som_vending.dm`; the module-on build has 0 errors and the
  base-off error count is unchanged by this work.

### Follow-up bug fixes

- **Underwear/genital layer mix-up**: commit `f8710e83589` refreshes the genital
  overlay when underwear, shirts or bras change and when a human turns. It is in
  `ntfdev` and this branch, but not in `feature/job-board` or `fix/port-menus`;
  if one of those branches is deployed, it needs that commit. Residual
  module-only fixes made here:
  - Characters with only a penis now render their genital layer instead of
    skipping it.
  - Facehuggers worn in the underwear or shirt slot keep their own
    `FACEHUGGER_LAYER` when facing north instead of being pushed under
    uniforms/suits by the normal north clothing shift.
  - The dancing pole uses `setDir()` instead of writing `dir` directly, so
    directional clothing and genital layers refresh during the dance.
- **Facehugger variants/abilities/special modes**:
  - Ordinary facehuggers use the adult parent type again: they can attach to
    the face, underwear or shirt slot, leave embryos up to
    `GLOB.max_larva_count_per_mob`, and die; latching huggers are children that
    stay on. This restores the normal three-slot/multi-larva behavior in
    ordinary, Crash/Nuclear War and Secret of Life modes.
  - The medihugger has its cargo supply crate again.
  - Oviposition carriers get the right-click latching-egg toggle and matching
    action icon; the carrier hugger selector uses the adult action sheet for
    tricordrazine and aphrotoxin huggers.
- **Adult symptom/birth text**: pref-aware host text is restored through the
  `show_symptoms`/`show_burst_start`/`show_burst` hooks in base `embryo.dm` and
  the module override in `code/modules/mob/living/carbon/xenomorph/embryo.dm`.
  The base keeps its original non-adult text when the module is off. The base
  build with `NTF_NSFW` off still has pre-existing adult-type references in
  `som_vending.dm` that are unrelated to this branch.

### Tests

Module tests live under `code/modules/unit_tests/` and compile only in
`UNIT_TESTS` builds: `rivermist_port_tests.dm`, `prefs_kinks_tests.dm`,
`scene_tests.dm`, `body_adapter_tests.dm`, `storage_tests.dm`,
`horny_expansion_tests.dm`, `port_extra_actions_tests.dm`,
`npc_extra_tests.dm`, `leech_extra_tests.dm`, `tear_stockings_tests.dm`,
`feather_tickling_tests.dm`, `custom_actions_tests.dm`, `facehugger_tests.dm`,
`layer_tests.dm`, `stress_aftermath_tests.dm`, `held_bellyriding_tests.dm`,
`knot_status_tests.dm`, `self_oral_head_tests.dm`, `spider_lap_tests.dm`,
`partner_notes_tests.dm`, `sex_lock_tests.dm`,
`custom_action_completion_tests.dm` and `anus_exposure_tests.dm`. They cover the
ERP preference round-trip/cache and full reference preference set, kink
storage/UI/helpers, scene patterns/supersession and pattern stress, body/organ
mirroring and fluids (including the separate anus model), storage layers/actions/
cleanup, horny AI profiles/consent/claims/pack support and act choices, Lap,
foot/nipple/NPC actions, leech subtypes, sexcon orgasm/clench mechanics, leech
attachment and variants, normal/latching facehugger behavior, hugger mappings
and the medihugger crate, underwear/genital overlay refresh and direction
handling, stress events/timers/tiers, Public Risk and climax quality, aftermath
weariness/undoing/aftercare/come_undone, held-mob pickup/actions/Squirm,
bellyriding harness/buckle/actions/cleanup, knot statuses/hook/escape,
self-oral/head-guided oral, partner notes, sex locks, custom-action climax
routing and import/export, mouth locks/gags, tear-stocking plain socks and
feather limb/head clothing.

Verified state for this branch:

- Normal module-on compile: 0 errors, 4 warnings (3 compile-option warnings and
  the pre-existing `aphro_data.dm` unused variable).
- Module TGUI build: success (`node modular_ntf_nsfw/tgui/build.cjs`), including
  the Mob Interaction aftermath/stress/notes UI and the SexPrefs Custom Actions
  import/export UI.
- All 50 module unit tests run together under `-DCBT -DCIBUILDING`: PASS
  (36 prior tests + 14 new tests for stress/aftermath/kink stress, held mobs,
  bellyriding, knot statuses, self-oral/head oral, spider lap, partner notes,
  sex locks, custom climax/import-export, mouth gags, anus exposure, and the
  expanded tear/feather checks). The test log also records two pre-existing base
  helmet `update_overlays` runtimes at map init and teardown
  `get_reagent_amount` runtimes from test-body cleanup; none involve the adult
  module code.
- Base-off compile: same 30 pre-existing `som_vending.dm` adult-type errors as
  before this work; no new errors in the module hooks or the rest of the base.

While developing, temporarily set `focus = TRUE` on one test (or your own) and
run the normal CI test flow; the committed state leaves all `focus = FALSE`. The
current NTF tree has pre-existing unrelated issues in full CI (vendor references
to adult types when `NTF_NSFW` is off, and unrelated mech/power-armor test
compile errors), so use the module-enabled test build and trim those unrelated
test includes as needed.

## Quick verification checklist

From the repository root:

```powershell
# Base: default, NTF_NSFW commented out
& 'C:\Program Files\BYOND\bin\dm.exe' tgmc.dme

# Module: uncomment #define NTF_NSFW in config.dm, then
& 'C:\Program Files\BYOND\bin\dm.exe' tgmc.dme

# Base TGUI
cd tgui
node .yarn/releases/yarn-4.9.1.cjs tgui:build

# Module TGUI
cd ..
node modular_ntf_nsfw/tgui/build.cjs
```

Expected result: both DM builds finish with zero errors, and both TGUI builds
produce their bundles without leaving the copied adult TSX files in the base
source tree. `tgmc.dme` should contain no `modular_ntf_nsfw` include entries; the
module is pulled in through `ntf_modular/zz_nsfw_bridge.dm`. The base build
currently reports the three compile-option warnings; the module build adds its
existing unused-variable warning in `aphro_data.dm`. Any
`override_before_def` or `var_before_def` warnings mean the module has been
placed before the base definitions during compilation.
