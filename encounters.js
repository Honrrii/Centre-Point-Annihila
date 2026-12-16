// Bestiary order is persistent. Name | CR AC HP attack bonus DC | movement | ability scores | strike | signature action.
// A leading count on the strike is the number of attacks per Attack action.
const profiles = `
Tintinnel|0 12 3 3 10|swim 40|2 13 10 3 12 6|Tail tap • 1 thunder|Thirteenth note • Creatures within 10 ft make a Wisdom save or lose reactions until the fish’s next turn. Underwater the radius doubles.
Veyr of the Six Tracks|4 15 85 6 14|60|18 14 16 8 17 12|2× Spire • 2d8+4 piercing|Avalanche path • Move up to 60 ft without provoking. Creatures crossed make a Dexterity save or take 4d8 cold and fall prone. One willing rider travels safely.
Korrum, the Walking Kiln|8 19 154 8 16|25|20 8 22 5 13 7|2× Cinder jaw • 3d10+5 fire|Foundry spill • A 30 ft cone deals 10d6 fire, Dexterity half. The ground costs double movement for one minute. Immune to fire.
Zafiri|3 14 60 5 13|20, fly 90|12 17 12 7 14 13|2× Sun fang • 1d8+3 radiant|Hot updraft • Creatures in a 40 ft line make a Strength save or take 3d6 thunder and slide 20 ft. A cold coin grants advantage.
Orroch, the Hundred Witnesses|12 17 220 10 18|30|23 8 20 15 21 16|3× Root • 3d8+6 bludgeoning, reach 20 ft|Forest verdict • Choose a point within 90 ft. Each foe within 20 ft of it makes a Strength save or takes 6d10 piercing and is restrained until freed by an action and a successful Strength check. Returning a sapling releases all.
Somnalia|1/4 13 9 4 12|fly 35|2 15 10 8 14 12|Wing dust • 1d4 psychic|Sleep orbit • One creature within 20 ft makes a Wisdom save or falls unconscious for one minute. Damage or an ally’s action wakes it.
Ossyr, the Undead Overlord|23 21 390 15 23|40, fly 60|22 16 24 24 20 26|3× Census • 6d8+8 necrotic, range 120 ft|Roll call • Enemies within 60 ft take 16d8 necrotic, Constitution half. Failures cannot heal until next round. Once per round after another turn, teleport to a named grave within 120 ft and make one Census attack. Immune to poison and necrotic. Defeat destroys only this body until Fen records his death.
Pharagos|19 20 320 13 21|swim 100|27 12 24 16 20 19|3× Keel crush • 5d10+8 bludgeoning, reach 30 ft|False harbor • Creatures in a 90 ft cone make a Wisdom save or swim 40 ft toward the light and take 12d8 psychic. A familiar shanty grants advantage. Ships move with their captains.
Nimmi|0 13 2 4 10|30, swim 20|2 15 9 5 13 10|Nibble • 1 piercing|Pocket silence • A 5 ft radius around its shell blocks sound until next turn. A Wisdom check as an action identifies the shell holding a stolen whisper.
Kestra the Unbinder|2 14 38 5 13|10, fly 60|8 16 12 12 14 16|2× Snip • 1d6+3 slashing|Cut the chorus • One speaker within 30 ft makes a Charisma save or loses speech for one minute. Repeat at each turn’s end. Offering a sincere vow restores speech.
IX, Meridian Engine|17 20 280 13 21|30, fly 40|18 16 22 26 20 16|3× Solar lens • 4d10+8 radiant, range 90 ft|Fork reality • Two creatures within 60 ft make Intelligence saves or exchange positions with simulated copies, taking 10d8 force and becoming stunned until the engine’s next turn. Once per round as a reaction impose disadvantage on a visible attack.
Ulmogh|21 19 365 14 22|swim 90, fly 50|28 16 25 18 20 18|3× Horizon fold • 5d10+8 force, reach 40 ft|Close distance • All creatures within 90 ft make Strength saves or are pulled adjacent and take 14d10 force. A continuous rope anchored outside the radius prevents the pull and halves damage on failure.
Folia|0 14 2 4 11|40|1 18 6 9 13 8|Paper edge • 1 slashing|Envelope • Fold flat and pass under a door up to 30 ft away. A Dexterity check intercepts it as a reaction. Vulnerable to fire.
Brasswick Borough|10 20 190 10 17|30, fly 40|23 9 21 8 14 8|2× Lift horn • 4d10+6 piercing, reach 15 ft|Emergency ascent • Take flight up to 40 ft. Unsecured riders make Dexterity saves or fall from their starting height. Ground creatures within 15 ft take 8d8 thunder, Constitution half.
Dame Versa|6 15 105 7 15|fly 40|9 18 14 17 15 19|2× Silver shard • 3d6+4 psychic, range 60 ft|Better self • A creature seeing her face within 30 ft makes a Charisma save or is charmed for one minute. While charmed it spends its action admiring the mirror. Repeat after damage or at turn end.
Mara of the Lost Fleet|13 17 255 11 19|swim 80|26 10 23 14 20 15|2× Fluke • 6d10+8 bludgeoning, reach 25 ft|All aboard • A 60 ft cone deals 12d8 thunder, Constitution half. Failures are pushed 30 ft onto her deck. A child asking for passage turns this into a harmless rescue.
Honeymantle|5 14 96 7 15|40, climb 30|18 14 17 11 15 9|2× Comb rake • 2d10+4 piercing|Disperse • Become a swarm until next turn. Move 30 ft through creatures. Each crossed makes a Constitution save or takes 5d6 poison and is poisoned for one round. Can pass through cracks during this move.
Rhoswen|3 14 62 5 13|50|16 16 14 9 16 12|2× Thorn bite • 1d8+3 piercing|Claim kin • Mark a willing ally within 30 ft for one minute. When it is hit, use a reaction to take the damage instead. The attacker makes a Wisdom save or becomes frightened until next turn.
Ostevara|1 13 22 4 12|30, climb 30|14 14 12 6 12 5|Bite • 1d6+2 piercing|Web • A target within 20 ft makes a Dexterity save or is restrained. An action and a Strength check frees it. Destroying its loom ends all webs. Flees at half HP.
Pip of the Embers|1/2 13 16 4 12|25, fly 25|8 15 12 8 14 12|Nibble • 1d6+2 fire|Blue sneeze • Creatures in a 10 ft cone take 2d6 fire, Dexterity half. Poisoned food in the area glows blue for an hour. Immune to fire.
Brother Agaric|4 13 78 6 14|25|10 12 16 18 18 12|2× Spore pulse • 2d6+4 poison, range 40 ft|Many ages • Creatures within 15 ft make a Constitution save or take 4d6 poison and lose half their speed for a minute. Repeat at turn end. Teleport to a visible mushroom within 60 ft.
Skimmer-of-Two-Skies|1/4 14 10 4 12|fly 60, swim 40|4 18 10 5 14 7|Dive • 1d4+2 piercing|Part river • Open a dry 30 ft passage for one round. When it closes, occupants make a Strength save or are swept 20 ft downstream.
Ossandra in Bloom|9 17 165 9 17|20, swim 60, burrow 30|21 14 20 7 16 12|2× Blossom jaw • 4d8+5 piercing, reach 15 ft|Salt spring • Erupt through stone within 30 ft. Creatures within 15 ft of emergence take 9d8 cold, Dexterity half. Failures fall prone. Leaves a pool of potable water.
The Argosy of Eyes|7 16 118 8 16|30, fly 30|8 18 15 20 19 16|2× Glance • 3d10+4 psychic, range 60 ft|Discard tomorrow • Up to three targets within 60 ft make Intelligence saves. On failure take 5d8 psychic and roll the next d20 test twice, using the lower roll. Blind to invisible creatures.
Pale Deputy|2 13 40 5 13|10, fly 50|7 16 12 15 14 17|Talons • 2d8+3 slashing|Take office • Copy a sleeper’s face and voice for eight hours. One listener within 30 ft makes a Wisdom save or trusts its identity until contradicted by evidence. An Investigation check exposes the disguise.
Gharash|6 16 114 8 15|40, burrow 50|20 14 18 4 16 6|2× Bite • 2d12+5 piercing|Liquefy • Creatures standing on sand within 20 ft make Dexterity saves or take 6d6 bludgeoning and sink waist-deep, restrained until they or an ally succeed on a Strength check as an action.
Pond Prophet|1/8 12 6 3 11|20, swim 30|4 13 10 6 15 8|Tongue • 1 bludgeoning, reach 10 ft|Future meal • One Tiny creature within 10 ft must make a Dexterity save or be pulled adjacent. Feed it a fly to gain advantage on the next initiative roll within an hour.
Caelopine|8 16 150 9 16|50|21 14 18 9 18 14|2× Hoof • 4d8+5 bludgeoning|Sift magic • End one spell of level 3 or lower within 30 ft. Its caster makes a Charisma save or takes 6d8 force. The grazer regains 20 HP if the spell ends.
King Ruska|7 16 125 8 16|60|20 16 18 12 17 18|2× Claw • 3d8+5 slashing|Early autumn • A 30 ft cone deals 8d6 cold, Constitution half. On failure speed is halved until next round. Nonmagical foliage turns to mulch.
Nesh of the Rushes|5 15 94 7 15|25, swim 60|19 13 18 6 15 7|Bite • 4d10+4 piercing|Undertow • One adjacent Large or smaller target makes a Strength save or takes 3d10 bludgeoning and is grappled. Swim up to 30 ft with it. Escape with an action and Athletics or Acrobatics.
The Gaoler Adrift|3 13 55 5 13|swim 40, fly 15|10 16 13 14 15 9|2× Key sting • 1d8+3 lightning|Seal joints • One target within 20 ft makes a Constitution save or is paralyzed until next turn. An adjacent ally can turn a dangling key as an action to end this early.
Pharaobel|11 21 195 10 18|15, climb 15|23 5 24 12 17 11|2× Tomb ram • 5d8+6 bludgeoning|Dynastic edict • Creatures on or within 30 ft of the shell make Wisdom saves or take 8d8 psychic and kneel prone until next round. Speaking a buried ruler’s name grants immunity for one day.
`
  .trim()
  .split('\n')
profiles.push(
  ...`
Lantern Thane|9 17 170 9 17|35|22 9 21 7 14 10|2× Ice fist • 4d8+6 cold|Preserve • An adjacent Large or smaller target makes a Strength save or takes 6d8 cold and is restrained until next turn. A hospital sign frees it immediately. Immune to cold.
Bront of the Pass|5 16 90 7 15|45|19 13 18 13 15 16|2× Horn • 2d10+4 bludgeoning|Rebuttal • Creatures in a 30 ft cone take 6d8 thunder, Constitution half. Failures are deafened for one minute. A successful Persuasion check persuades Bront to delay until the next round.
Madam Souchong|1/8 14 7 3 11|20, swim 15|6 14 10 11 12 14|Pinch • 1d4 slashing|Scalding gossip • One target within 10 ft makes a Dexterity save or takes 1d6 fire and blurts the last rumor it heard.
Pelagic Scribe|1 14 25 5 13|swim 70|12 17 12 15 14 8|Quill • 2d6+3 piercing|Ink warning • Darken a 15 ft sphere underwater for one minute. Creatures inside when it forms make Constitution saves or are blinded until they leave. The scribe sees through ink.
Pendula|1/4 15 8 5 12|fly 40|2 17 10 8 13 6|Sting • 1d4+1 lightning|Steal seconds • One creature within 15 ft makes a Wisdom save or loses 15 ft of speed until next turn. The bee immediately flies that far without provoking.
Here and Yonder|2 13 45 5 13|40|16 12 16 10 16 10|Kick • 2d8+3 bludgeoning|Two roads • Split into two bodies within 30 ft until next round. They share HP and actions. Each adjacent foe makes a Dexterity save or takes 2d6 force once. Rejoin at either body.
Irielle|6 15 102 7 15|30, swim 60|14 18 16 14 18 17|2× Coral sweep • 3d6+4 slashing|Final step • Grow a 20 ft line of coral within 60 ft for one minute. Creatures there take 6d8 piercing, Dexterity half. Failures are restrained until they use an action to break free.
The Night Seamstress|12 18 218 10 18|fly 90|16 22 18 17 21 15|3× Needle tail • 3d8+6 radiant, reach 15 ft|Stitch sky • Close a portal within 90 ft for one minute. Creatures within 20 ft of that point make Dexterity saves or take 10d8 radiant and cannot teleport until next turn.
Campanella|10 17 185 10 17|45|23 10 21 12 18 13|2× Tusk • 4d10+6 piercing|Last service • Creatures within 40 ft take 9d8 thunder, Constitution half. A failed save also frightens for one round. Naming someone who lived here grants advantage.
The Errant Catalogue|7 16 120 8 16|40, climb 30|18 14 18 20 13 9|3× Binding • 2d8+4 bludgeoning|Redact • One spellcaster within 60 ft makes an Intelligence save or takes 7d8 psychic and cannot cast its last spell for one minute. Returning a book ends the ban.
Monsieur Décrescent|11 17 192 10 18|40, fly 50|12 22 16 16 18 21|3× Crescent • 3d8+6 cold, range 80 ft|Sliver • A 60 ft line deals 10d8 cold, Dexterity half. On failure the target becomes paper thin and vulnerable to thunder until next turn. Bright sunlight prevents this action.
Saff, the Third Eye|1/2 13 18 4 12|25, climb 25|5 15 12 9 16 14|Warm touch • 1d6+2 fire|Unburden • One creature within 15 ft makes a Wisdom save or is incapacitated by regret until next turn. A willing confession instead restores 1d6 HP once per day per creature.
Krysalis|5 18 84 7 15|35, burrow 20|18 15 16 6 14 9|2× Scale lash • 2d10+4 slashing|Echo impact • If struck since its last turn, roll 40 ft. Creatures crossed take 5d8 thunder, Strength half. Failures fall prone. Resistant to thunder.
Prince Morel|3 13 58 5 13|25, swim 30|10 16 14 14 13 17|2× Royal spit • 1d8+3 poison, range 30 ft|Coronation • One creature within 20 ft makes a Constitution save or takes 3d8 poison and is charmed for a minute. Repeat at turn end or remove the crown with an adjacent action.
The Ferryman’s Grace|2 14 42 5 13|20, swim 50, fly 50|13 16 14 12 16 14|2× Bone wing • 1d6+3 bludgeoning|Borrow breath • One creature within 20 ft makes a Constitution save or takes 3d6 necrotic and cannot speak until next turn. A willing rider can breathe underwater for an hour instead.
Vaelora, Mother of Shores|26 22 510 17 24|60, swim 120|30 8 30 18 24 18|3× Tremor • 7d10+10 bludgeoning, reach 60 ft|Calving tide • A 120 ft cone deals 20d8 bludgeoning, Strength half. Failures wash 60 ft away. High ground shelters creatures. These stats represent one limb. At zero HP she withdraws and the coastline shifts.
Bobbini|1/4 13 11 4 12|fly 35, swim 25|6 16 11 9 13 11|Tentacle • 1d4+2 bludgeoning|Pepper burst • Creatures in a 10 ft cone make Constitution saves or sneeze and lose reactions until next turn. Fly 25 ft backward immediately.
Cierelle|4 15 74 6 14|50|9 18 15 13 17 18|2× Candle bite • 2d8+4 fire|Path home • Teleport with a willing companion to a flame within 60 ft. Adjacent enemies at departure make Wisdom saves or take 4d8 psychic and flee 15 ft as a reaction.
Grandsire Deluge|16 19 288 13 20|50, swim 50|27 11 24 14 21 17|3× Torrent • 4d10+8 bludgeoning, range 100 ft|Long sorrow • A 90 ft cone deals 14d8 cold, Strength half. Failures fall prone and slide 40 ft. A successful Performance check to make him laugh cancels the next torrent.
Vellum|3 15 60 6 14|50, fly 40|14 18 14 9 16 12|2× Dream bite • 1d8+4 psychic|Soothe • One creature within 30 ft makes a Wisdom save or falls asleep for one minute, ending on damage or an ally’s action. A willing sleeper also ends the frightened condition.
Sixty-First|14 18 230 11 19|fly 60|12 22 20 22 20 16|3× Lost tick • 4d8+6 force, range 90 ft|Hold the instant • Creatures in a 15 ft radius within 60 ft make Wisdom saves or take 8d8 force and are stunned until next turn. Once per round as a reaction swap initiative with a willing creature next round.
Pipseed|0 12 2 2 10|15, fly 20|2 14 8 3 13 9|Peck • 1 piercing|Sudden spring • Roots snare one adjacent foot. A Dexterity save avoids losing all movement until next turn. Watering the roots releases the foot and produces an edible berry.
The Empty Interval|18 19 310 13 21|40, burrow 80|26 14 24 8 18 7|3× Hollow • 5d8+8 force, reach 20 ft|Scoop • One Large or smaller adjacent creature makes a Dexterity save or is swallowed, blinded and restrained, taking 8d8 acid at the start of each turn. Dealing 25 damage from inside in one turn ejects all occupants. Death releases them.
Boro of the Ten Signs|4 14 80 6 14|35, climb 40|18 14 17 14 17 12|2× Palm • 2d8+4 bludgeoning|Traveling garden • Pollen in a 15 ft radius heals allies for 2d8 HP. Enemies make Constitution saves or take 3d8 poison. An ally benefits once per day.
Viridia in Refraction|8 17 148 9 17|90|18 20 18 9 16 14|2× Glass hoof • 4d8+5 slashing|Prism sprint • Move 60 ft without provoking. Creatures crossed take 8d8 radiant, Dexterity half. Failures are blinded until next turn. Requires bright light.
Seneschal Claret|15 20 258 12 20|35, swim 60|25 10 24 13 19 16|3× Pincer • 4d8+7 bludgeoning, reach 20 ft|Molt • Drop the shell. Creatures within 25 ft take 12d8 bludgeoning, Dexterity half. AC falls to 16 until next dawn. Once per day.
Nimbuskin|1 13 26 4 12|35, fly 20|8 15 14 5 12 11|Static butt • 2d6+2 lightning|Cloudburst • Creatures within 10 ft take 3d6 lightning, Dexterity half. Grounding the fleece prevents this for one round. Immune to lightning.
Nul, the Far Appetite|28 22 560 17 25|fly 120|30 18 28 25 24 30|3× Consume • 8d10+10 force, range 150 ft|Erase difference • Up to six targets within 120 ft make Charisma saves or take 18d8 psychic and lose resistances for one round. After another turn once per round, move a target 30 ft unless it passes a Strength save. At zero HP this manifestation closes for a year.
`
    .trim()
    .split('\n'),
)

// Mechanical size is separate from the narrative scale of a manifestation.
const sizeCodes = [
  'TLHGGT',
  'MGTMMG',
  'TGMGLL',
  'LSTTHM',
  'TLTHLH',
  'MGHLTM',
  'TLMHGH',
  'HTLSMG',
  'TSGLMT',
  'GLLGSG',
].join('')
const sizes = { T: 'Tiny', S: 'Small', M: 'Medium', L: 'Large', H: 'Huge', G: 'Gargantuan' }
const xp = [
  10, 200, 450, 700, 1100, 1800, 2300, 2900, 3900, 5000, 5900, 7200, 8400, 10000, 11500, 13000, 15000,
  18000, 20000, 22000, 25000, 33000, 41000, 50000, 62000, 75000, 90000, 105000, 120000, 135000, 155000,
]
const crLabel = (cr) => ({ 0.125: '1/8', 0.25: '1/4', 0.5: '1/2' })[cr] || String(cr)
const signed = (n) => (n >= 0 ? '+' + n : String(n))
const stats = profiles.map((line, i) => {
  const [name, values, speed, scores, strike, move] = line.split('|')
  const [cr, ac, hp, hit, dc] = values.split(' ')
  const creature = beasts[i]
  creature.alias = creature.name
  creature.name = name
  creature.rating = 'CR ' + cr
  return { cr, ac, hp, hit, dc, speed, scores: scores.split(' ').map(Number), strike, move }
})
lands[5].alias = 'Thornwake'
lands[26].alias = 'Bonewake'
const places = [...lands, ...secrets]
regions.forEach(([scene, rows], i) => {
  rows.sort((a, b) => a[1] - b[1])
  places[i].residents = rows.map((r) => r[0]).join(', ')
})
function statBlock(e) {
  const index = beasts.indexOf(e)
  const { cr, ac, hp, hit, dc, speed, scores, strike, move } = stats[index]
  const reward = xp[cr] ?? { '1/8': 25, '1/4': 50, '1/2': 100 }[cr]
  const abilities = scores
    .map(
      (v, i) =>
        '<span>' +
        ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'][i] +
        '<strong>' +
        v +
        '</strong>' +
        signed(Math.floor(v / 2) - 5) +
        '</span>',
    )
    .join('')
  const [title, effect] = move.split(' • ')
  const attacks = strike.split(' • ')
  return `<section class="rules">
    <div class="numbers"><b>CR ${cr}</b><b>AC ${ac}</b><b>HP ${hp}</b><b>DC ${dc}</b></div>
    <p>${sizes[sizeCodes[index]]} · ${e.scale} · ${reward.toLocaleString('en-US')} XP<br>Speed ${speed} ft · Initiative ${signed(Math.floor(scores[1] / 2) - 5)} · Passive Perception ${5 + Math.floor(scores[4] / 2)}</p>
    <div class="abilities">${abilities}</div>
    <p><strong>${attacks[0]}</strong> +${hit} to hit · ${attacks[1]}</p>
    <p><strong>${title}</strong> · ${move.includes('Once per day') ? '1/day' : 'Recharge 5–6'}<br>${effect}</p>
    <details><summary>GM rules · Homebrew</summary><p>Use DC ${dc} for listed saves, checks and attempts to befriend or study this being. Roll d20 + the ability modifier for its own saves. Attacks target one creature at 5 ft unless specified. A count grants that many attacks per Attack action. A line is 5 ft wide.</p><p>The signature move replaces the Attack action. Start ready. For recharge moves roll a d6 at the start of each turn. Passive defenses and reactions always apply. “Next turn” means the start of this being’s next turn unless specified. CR is estimated. Use a local manifestation for world-scale beings.</p></details>
  </section>`
}
function regionalTable(e) {
  const [scene, rows] = regions[places.indexOf(e)]
  return `<section class="regional"><h3>D&D encounters · ${rows.length}</h3>
    <p>${scene}</p>
    <table><thead><tr><th>SRD 5.2.1</th><th>CR</th><th>AC</th><th>HP</th></tr></thead>
    <tbody>${rows.map(([name, cr, ac, hp]) => `<tr><td>${name}</td><td>${crLabel(cr)}</td><td>${ac}</td><td>${hp}</td></tr>`).join('')}</tbody></table>
    <details><summary>Source & credits</summary><p>Regional selections and condensed numbers adapted via Open Character Format. This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by Wizards of the Coast LLC, available at <a href="https://www.dndbeyond.com/srd" target="_blank" rel="noopener">https://www.dndbeyond.com/srd</a>. The SRD 5.2.1 is licensed under the Creative Commons Attribution 4.0 International License, available at <a href="https://creativecommons.org/licenses/by/4.0/legalcode" target="_blank" rel="noopener">https://creativecommons.org/licenses/by/4.0/legalcode</a>.</p></details>
  </section>`
}
