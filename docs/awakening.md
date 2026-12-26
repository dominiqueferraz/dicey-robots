# Chapter 1 — Awakening

[Campaign design](game-design.md) — First playable expedition

**Build notes.** The playable chapter uses tap-through illustrations in the duel renderer. The shot list and inspection gestures below describe the intended direction. The current hangar uses three named selection buttons and distinct wake poses. Route tabs preview the shaft or conduit, salvage and the first two moves. Each fight keeps the location shown in its preview. Text and die highlights guide the first turns. The reactor briefing shows the fitted part and offers Workshop and Swap combos. Power is available from the first fight. The city signal previews Chapter 2. Cinematic staging, unique inspection gestures and a dedicated archive remain design targets.

**Mission** — Bring the defence facility back online before the invaders strip its reactor.

**Player arc** — Wake a machine, learn to read an attack, decide what to salvage, use a signature power and defeat the machine attached to the reactor.

**Story arc** — The mecha starts by obeying an order. It ends by making a choice the order never covered.

Budget 10–15 minutes for a first clear. Three duels, one fork, one fitting stop. No currencies, research menus, Heat, random afflictions or compulsory reading. Design both routes to be winnable with every starter.

## 1 — The return

The opening advances one scene per tap. Continue restores the current scene. Tap Home in the chapter header to leave without losing progress.

| Scene | What the player learns |
| --- | --- |
| Reservoir | A blackbird pulls copper wire from a traffic light above a drowned highway. The light blinks after centuries of silence. |
| Orbital scan | Three black ships slide into formation. The defence network beneath the lake recognises the pattern. |
| War archive | The last train never left. The fleet disappeared and the archive recorded human extinction. |
| Shutter 03 | The bird weaves the copper into a nest on the sill where the shutter closes. Three defence units call for pilots and receive no answer. They can operate autonomously. |

The nest is new. Restoring power later restarts the shutter motor and puts the bird in danger.

<a id="selection"></a>
## 2 — Choose a mecha

Tap a name to rotate that robot forward. A new choice redirects the turn from its current position. Reduced motion brings the selected robot forward immediately. The tabs, arena and Wake button keep their positions as the text changes. Selecting a name previews the hull, passive and power. **Wake** starts the expedition and saves the unit’s first memory scene.

| | Magpie | Anvil | Spark |
| --- | --- | --- | --- |
| Record | Adaptive Recovery Unit | Civilian Evacuation Defence Unit | Experimental Interception Unit |
| Inspect animation | Catches a falling bolt and pockets it | Braces a sagging beam over the adjacent bay | Lights up every lamp in the row, then dims sheepishly |
| Last record | “Bring everyone home.” | “Hold until evacuation is complete.” | “Field trials pending.” |
| Hull | 60 | 85 | 50 |
| Passive card | **Resourceful** — First tuning step is free. | **Reinforced** — Carry up to 4 unused shield points into the next turn. | **Resonance** — Stack overlapping combos and gain +2 damage for a pair. |
| Core card | **Spare Parts** — Copy a loaded die. | **Entrench** — Double shield. Strike with the excess. | **Synchronize** — Make one die match another. |
| Suggested for | Adjusting a hand | Planning defence | Chasing combinations |

Magpie has a swept crest, a hinged feather guard and recovery jaws. Anvil braces behind a tower shield, with a recoil rail seated in the shoulder. Spark crouches on long lower legs and carries a circular capacitor that swings forward to block. The hangar previews an arm lift, a shield brace and a running start respectively.

Long-press a robot in the hangar or tap the parts card to open its profile. During a fight, long-press your robot to check the current equipment and core charge under Loadout. Tap or swipe to Combos for patterns, effects and spent moves. Inspecting the profile preserves the turn. The three mounts handle melee damage, piercing shots (4–6) and block in that order. Each original part adds its own bonus to its output. A shared salvage part replaces only the corresponding mount and bonus. Shield spare preserves all three.

| Starting loadout | Magpie | Anvil | Spark |
| --- | --- | --- | --- |
| Parts | Claw, Sling, Wing | Ram, Mortar, Wall | Coil, Arc, Field |
| Part bonus | +1 for two consecutive faces in the part | +1 per six | +1 for equal faces in the part |
| Signature | Rake +7 for 1, 3, 5 | Brace +4 and full block for 2, 4, 6 | Surge +6 for three alike |
| Straight of 4 or more | Slipstream +14 | Barrage +11 | Flash +12 |
| Full House, full block | Feint +9 | Bulwark +13 | Polarity +10 |
| Four alike, stun | Dive +16 | Quake +15 | Blackout +14 |
| Five alike, stun | Skyfall +28 | Siege +32 | Nova +30 |

Keep the arena at least half the usable height below the health bar. Put the core between Reroll and Attack. Use the same beveled frame for all three buttons. Show status icons in the robot’s bubble. The waveform marks Resonance, the shield marks carried block and the lightning core marks an active power. Make space for Hold and Tune by collapsing combo titles and icons on short screens while retaining the dice patterns. Keep their original silhouettes visible during play. Read the card in a stable order for assistive technology. Do not assign difficulty by colour.

### First-pass rules for the three kits

- **Magpie.** Give three effective tuning steps each turn. Show the first as free, then the two standard pips. Refund by net distance. Spare Parts projects a copy into a free socket on the same part. The copy supplies output and counts for patterns, never draws a replacement and vanishes on commit. Show the extra die as an outline. A full part cannot accept a copy.
- **Anvil.** After blocking, carry at most four unused points to the next turn. Use carried block first. Unspent carry expires after that turn. Entrench doubles freshly generated block, then converts its surplus after covering the forecast hit into piercing damage instead of carrying it. Calculate against the announced hit even if that damage wins. A cancelled or fully blocked move from a routine still reserves its announced hit for this calculation. Example: 3 carried, 8 fresh and 12 incoming yield 7 damage and no carry.
- **Spark.** A loaded pair adds two piercing damage once per turn, including when part of a larger match. Only Spark fires multiple overlapping combos. Four equal faces trigger Blackout and Surge for 20 bonus damage before the pair bonus. Five equal faces can also trigger Nova. Preview all unspent matches in gold. Keep the damage and block totals above the active symbols. Show individual bonuses on their combo slots. Explain skipping a combo in the profile. Tap any to reserve it for later and tap again to restore it. Attack spends all gold combos, applies their effects and replaces each loaded die once. Magpie, Anvil and Classic duel highlight one combo at a time and may switch it before committing. Synchronize selects a source die and a different target. Apply the copied face without changing tuning costs. Disallow an illegal loaded result. A spent target draws normally. An unspent target reverts to its underlying tuned face after this turn.

Each mecha starts every campaign encounter with one core charge. An unused charge expires at the end of the fight.

Tap **Power** to activate Entrench immediately. For Spare Parts, tap a loaded die with a free socket. For Synchronize, choose a face, then tap a legal target. The last tap applies the effect and replaces **Power** with **Undo** in the same position. Show only legal choices and explain when none are available. While a power is active, pause tutorial hints and use the bubble and Undo button as feedback. Moving or holding dice keeps the power active. Spare Parts travels with its die and requires two free sockets when reloaded. Synchronize uses the copied face for placement. **Undo** restores the original face, returning the die to the hand if its socket no longer accepts it. Tuning or rerolling cancels the effect. Selecting a routine keeps it active. Only Attack spends the charge.

### Combo library

Every robot keeps five equipped routines. The three sets of starting attacks above remain exclusive to their robots. The Small Straight takes four or more consecutive faces. A Large Straight can also trigger it. Magpie and Anvil have a signature pattern in addition to the 13 standard categories. Spark already has Three of a Kind through Surge.

| Source | Routines added to campaign storage |
| --- | --- |
| Needle | Patch (Ones), Barrier (Twos), Gambit (Chance) |
| Clasp | Rewire (Threes), Boost (Fours) |
| Siphon | Breach (Fives), Impact (Sixes) |
| First recovered part | Overload (Large Straight), Flurry (Three of a Kind for Magpie and Anvil) |
| Collector | The routines from the other route |

Choose **Swap combos** in the hangar, at route choice or at the reactor. Select a slot and tap a replacement. It saves immediately. The displaced routine returns to the list. Each robot remembers its own five unique choices across expeditions. The library is shared across the campaign. A new game resets it. No swaps during a duel. A retry restores all five uses.

Each face routine triggers on one or more matching loaded dice. Patch repairs 4 hull per one before incoming damage, up to maximum hull. It stays unused at full hull. Barrier adds 4 block per two. Rewire adds one tuning step per three for the next turn only. Boost adds 4 melee per four before guard. Breach adds 5 piercing damage per five. Impact adds 6 damage per six.

Flurry deals 8 damage in three hits. Overload deals 18 piercing damage and cancels retaliation for five consecutive faces. Gambit adds the sum of five loaded dice. With a sixth virtual die, it takes the highest five. Spark can skip any individual match, including either straight, without spending it.

### Enemy movement and forecasts

Each forecast symbol identifies a move in the enemy’s cycle. The upper damage value accounts for the current defense. Expand the bubble to see the next move and its base attack and guard for that turn.

| Enemy | Motion in turn order |
| --- | --- |
| Needle | Probe darts forward and retracts. Scan sweeps a thin beam down the player. Pierce fires a short, narrow shot. |
| Clasp | Lock closes both arms around the target. Shear crosses the blades. Reset springs up from a crouch and recoils. |
| Siphon | Draw pulls light inward. Vent releases three puffs. Discharge sends a pulsing beam outward. |
| Collector | Sweep swings low to high. Lance aligns the arms and fires. Extract retracts the guard. Drop hangs in the air before slamming down. |

## 3 — Breach at the hangar

The unit wakes to its last record. Magpie checks the passenger list, Anvil’s evacuation timer has reached its limit and Spark’s lamps go out one by one. **Scan the roof** reveals Needle cutting the power cable and tracing it to the reactor. Stop the scout before it signals the fleet.

Optional gold bubbles point to the next die, selected weapon, Tune up, Attack, Reroll or the enemy forecast. They follow the scaled controls and let taps pass through. The gear menu toggles tips.

> LOCAL POWER ONLY<br>
> HOSTILE SCOUT — NEEDLE<br>
> PROTECT THE HANGAR

**Needle — Scout — 32 HP.** Repeat this sequence. Only the boss escalates.

| Move | Hit | Guard | Lesson |
| --- | ---: | ---: | --- |
| Probe | 6 | 1 | One six blocks the whole hit. Cannon bypasses guard. |
| Scan | 0 | 0 | Check the forecast and experiment with tuning safely. |
| Pierce | 6 | 0 | Use a shield or finish the fight before retaliation. |

Start and retry with seed 7. The hand is **4, 6, 2, 3, 1** and the queue is **5, 2, 3, 4, 5**. Show one short gold tip at a time. Mark the suggested die and destination without locking any controls. Recompute after each edit or reroll. The gear menu can hide the tips for this fight.

1. Tap 6, then the defensive part. Incoming damage falls to zero. Tap a loaded die to undo.
2. Load 4 in the piercing part and 3 and 2 in the melee part. Guard absorbs one point. Anvil can already use Brace or keep building the straight.
3. Load 1 in the defensive part to complete 1–4. Magpie deals 23 with Slipstream and the Claw bonus, Anvil deals 19 with Barrage and Spark deals 20 with Flash.
4. Tap the enemy bubble during Scan to see Pierce. Tune 3 to 4 with +. Load it and a 5 in the piercing part. Magpie can finish here. Anvil and Spark add another 5 in the melee part. Attack for a knockout.

Tap **Scrap Needle** to recover 1 scrap and the reactor map. A short transmission follows each win. The workshop keeps the longer record from each machine. Returning to the hangar directly from victory also banks the wreck once. Home preserves an unclaimed result.

On victory the Scout collapses. Its detached lens keeps trying to point through the floor. The mecha follows the cable to a schematic. The reactor is still running. Something is taking it apart.

## 4 — Choose a way down

> REACTOR OUTPUT FALLING<br>
> TWO ACCESS ROUTES AVAILABLE

Show two illuminated paths on the same cutaway. Selecting either previews its opponent, first two moves and guaranteed recovery options. **Enter** commits. No real-time countdown. Restore full hull at the hangar before departure. Record the other route for replay.

| | A — Maintenance shaft | B — Flooded conduit |
| --- | --- | --- |
| Read before entry | “Heavy guard. Recover a low-die weapon.” | “Heavy hits. Recover low-die armour.” |
| Opponent | Clasp, a Sentinel clamped to the lift | Siphon, a Harvester draining a submerged cable |
| Hull | 58 | 54 |
| First move | Lock — 6 hit, 10 guard | Draw — 12 hit, 1 guard |
| Second move | Shear — 14 hit, 0 guard | Vent — 0 hit, 5 guard |
| Third move | Reset — 4 hit, 6 guard | Discharge — 16 hit, 0 guard |
| Repeat | Lock → Shear → Reset | Draw → Vent → Discharge |
| What to notice | Its plates part just before Shear. Save fists for the opening or fire through the plates. | The cable brightens during Vent. Save shield dice for Discharge or use a cancelling routine. |

Both fights start with a fresh bag, all five routines and one core charge. On the first free low face, show **“Tune a die with + or −.”** If the player has a promising face and another free die, demonstrate **Hold** with a ring and pulse **Reroll**. After the first roll, show **“Loaded and held dice stay.”** Never promise a better roll. Let skipped hints remain available in the guide.

### Salvage and fitting

A gantry lifts the wreck. Follow a specific component from the wreck to its new mount. On route A the Sentinel had caught a human maintenance drill in its jaws. On B the Harvester had peeled reactive plates from a bulkhead. This lets the player fit human equipment before alien research is possible.

Clasp and Siphon each yield 2 scrap. Heat from atmospheric entry still glows on Clasp’s shell. Siphon’s scavenging exposes a human evacuation recording in the conduit. Tap one of three parts to store its blueprint and fit it immediately. An owned part is marked and can be refitted. Choosing a part opens the Collector briefing immediately. There, use **Workshop** to return to the standard kit or fit any stored part for free. Fit one at a time.

The workshop also opens at route selection and in the hangar. Spend 4 scrap to build and fit another part from any previously scrapped route enemy. This keeps the first choice meaningful with only 3 scrap before the boss. The Collector yields another 3 scrap and the gravity lens. There is no cost to carry a part into another expedition. Needle always uses the original kit.

**Return to hangar** keeps the current scene, including a pending recovery. After a win or loss, the button returns immediately. A win banks the wreck and preserves any pending part choice. An unfinished fight asks for confirmation before returning to preparation for the breach, route choice or the reactor. Choose a chassis and resume. Use **Home** to keep a turn in progress. After the city signal, the main hangar action leads to route choice. Replaying a fight earns scrap again, while retrying a loss or reopening a claimed reward adds nothing.

| Choice | Mount and rule | Trade-off against the boss |
| --- | --- | --- |
| A only — Drill | Replaces the melee part. Accept 1–3, double the sum, subtract guard once. | Two threes hit for 12 on an open turn. Fives and sixes lose a destination. |
| B only — Reactive armour | Replaces the defensive part. Accept 1–3, double the sum for block. Counts as shield for Anvil. | Two threes block 12. High dice cannot protect you here. |
| Either — Light cannon | Replaces the piercing part. Accept 3–6, pierce guard, add 1 once if loaded. | Threes become useful during heavy guard. Forgo the route-specific part. |
| Either — Shield spare | Keep all three original parts. Record its blueprint and fit a spare plate for +8 maximum and current hull while fitted. | More room for mistakes with the familiar socket rules. |

The gantry fully repairs the mecha. Inspect the robot at the reactor to review its equipment and core before the fight. The reactor schematic resolves into a live image.

## 5 — First boss — The Collector

A ring hangs vertically around the reactor. Three slender limbs are quietly unbolting it from the floor. One places a bolt into a perfectly ordered spiral of thousands of identical bolts. The mecha steps on one. All three arms stop.

The ring turns toward the player.

> COLOSSUS — THE COLLECTOR<br>
> REACTOR REMOVAL IN PROGRESS

**100 HP.** Use the prototype Anvil schedule under a new identity. The camera keeps the ring, working limbs and reactor visible. Animate the existing forecast before the corresponding pose. Do not conceal a second health bar or interrupt a planned turn with a phase transition.

| Turn | Move | Hit | Guard | Read and response |
| --- | --- | ---: | ---: | --- |
| 1 | Sweep | 9 | 3 | One limb swings wide. Decide how much damage to accept while setting up a pattern. |
| 2 | Lance | 12 | 5 | Two limbs align. Cannon bypasses the closed plates. |
| 3 | Extract | 0 | 12 | The guard retracts toward the core. Fire through guard, bank dice, or exploit excess shield with Entrench. |
| 4 | Drop | 20 | 0 | The Collector hangs over the mecha. Block, cancel, race the knockout or take the hit to exploit the opening. |

Repeat. Each completed cycle adds 3 to every damaging move. Extract stays at zero. Show the cycle arrow with **+3** during Drop and reflect the increase in the next forecast. The second cycle hits for 12, 15, 0 and 23. Even a cancelled Drop advances the cycle. A cracked outer ring at half hull is visual damage only.

**Why the core matters.** During Extract, Magpie can copy a lone Sling six into the empty second socket. Anvil can turn a pair of shield fives into 20 damage. Spark can turn 4, 4, 4, 5 into four fours, then load all four to cancel Drop with Blackout if still available. Show legal previews, never trigger these automatically. Saving a core for Drop must remain a real choice.

**Defeat.** A reserve winch drags the chassis back through the blast door. Show the last move and actual hull loss. Offer **Refit** and **Retry Collector**. Restore full hull, fresh routines and one charge. Keep the salvage choice. Retry the same opening seed to support learning. Never repeat the salvage award. Earlier defeats retry the current duel at full hull. Explain the checkpoint before docking.

## 6 — After the fight

The ring falls apart. The reactor settles back into its cradle. The last moving arm carefully returns a bolt to its spiral.

The gantry extracts the ring's **Gravity lens**. Mark it **Stored for research**. Show its recorded function, “Bends a projectile's path,” and a silhouette of a possible Cannon hybrid. No immediate alien fitting. The player gains a specimen, the chosen human blueprint, access to the three starters, a working assembly gantry and the command map.

Lights return down the tunnel in the opposite direction from the opening. An automatic order appears.

> SEAL EXTERIOR SHUTTERS<br>
> 01 CLOSED — 02 CLOSED — 03 OBSTRUCTED

The camera finds the nest. The shutter lowers. A metal hand stops it.

Magpie finds a recess and moves the nest with both hands. Anvil props the shutter with a broken strut. Spark pulses the motor just enough to lift the door a few centimetres. Hold on the bird slipping through. No reward toast over this moment.

> SHUTTER 03 — MANUAL OVERRIDE<br>
> AUTHORISATION: LOCAL UNIT

Inside command, an old evacuation channel blinks. A mechanical voice repeats a recorded instruction from the city.

> “Please remain on the platform. The next train will arrive shortly.”

A diagnostic line identifies the transmitter as an active **evacuation defence unit**. The city rail map lights up, station by station. Cut to **Chapter 2 — The Silent City**. Offer **Return to hangar** and **View signal**. Keep the other approach replayable from the map.

## 7 — First playable review

The numbers are starting hypotheses. Automated checks cover a lossless two-turn tutorial and a Fist-only recovery after three missed turns with all three starters. For a rough boss reference, a 50 HP chassis with no passive or core won 65 of 100 seeds (0–99) against the unmodified 100 HP schedule. Median winning length was eight turns. The same policy won zero at 130 HP and 150 HP. It sorted high to low, filled Cannon first, prioritised Shield over Fist on guarded damaging turns, otherwise favoured Fist, and accepted automatic routines without tuning or rerolls. This measures one policy only. No chapter playtest or human win rate is implied.

Before locking the chapter, test the following in the running campaign.

- Play all six chassis and route combinations. Include a standard-kit victory for each chassis. Compare turns, damage, rerolls, core use, salvage picks and retries. Investigate any compulsory build or dominant opener.
- Check that a player who skips every hint can still inspect rules and intent. Watch whether a first-time player can explain why Extract is safe and Drop is dangerous before it lands.
- Test illegal copies, refunded tuning, carried block expiry, excess conversion, pair removal, the sixth virtual die, undo, a cancelled Drop and a lethal attack. Preview and outcome must agree.
- Resume at selection, during playback, after route commitment, after fitting and after victory. Confirm one blueprint and one lens even after interruption.
- Review small phones and tablets on both platforms. Verify accessible names for all actions, gesture alternatives, reduced motion, contrast and readability of shutter 03. Ask what the mecha chose to do and why.
