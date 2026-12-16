// Each line is one entry. Fields are separated by pipes. IDs are stable for bookmarks.
function records(category, fields, source) {
  return source
    .trim()
    .split('\n')
    .map((line, i) => {
      const parts = line.split('|')
      if (parts.length !== fields.length) throw Error('Missing field in ' + line)
      return {
        category,
        id: category + i,
        ...Object.fromEntries(fields.map((key, j) => [key, parts[j]])),
      }
    })
}
const schools = records(
  'Arcana',
  ['name', 'patron', 'status', 'novice', 'master'],
  `
Hard magic|Ord, the Proof|Academies|Apprentices draw a triangle that holds exactly one cup of heat.|Rector Siv fits a winter into an equation. Erasing a term releases the difference.
Soft magic|Grandmother Perhaps|Oral tradition|Tell the fog why you need to get home. Sometimes it leads you.|Old Nel can persuade a tragedy to end a page early. She never knows which page.
Elemental|The Fourfold Calf|Common|Herd sparks back into a hearth with wet fingertips.|Ossa drives the monsoons to pasture on the sun.
Nature|Elder Pith|Common|Graft a listening leaf to your ear.|Gardener Tu gives entire cities roots so they can follow the rains.
Psychic|The Guest Behind the Eye|Licensed|Trade one sensation with a consenting friend.|Ivel shares a single calm thought across a stampeding population.
Divination|Senn of the Uncast Lot|Common|See the last hand to touch a coin.|Blind Hara reads the future in scars on people who have yet to be born.
Necromancy|The Empty Chair|Forbidden|Ask a tooth what its owner ate last.|Marrow-Dean Ess can raise a dead language. Its speakers come with it.
Technomancy|Saint Iteration|Guild secret|Teach a broken latch to remember being whole.|HYPER-intelligence Nine runs a working universe inside a seed to test a bridge design.
Conjuration|The Porter of Elsewhere|Academies|Call your lost button into your palm.|Master Pell borrows harbors, ships and all. Something of equal weight must go back.
Blood|Red Sister Ven|Forbidden|Warm a drop to find its pulse at a distance.|Vek can take a hereditary illness to trial before the first ancestor who carried it.
Abjuration|Lintel, the Last Beam|Common|Bar a doorway to a single named sound.|Abbess Key has kept death outside her sickroom for three dynasties.
Black magic|The Debt Beneath|Forbidden|Extinguish a candle by spending a happy memory.|Urr bought one extra sunrise with the names of a thousand cities.
Bestial|Six-Pawed Talla|Rangers|Grow whiskers sensitive to movement in the dark.|Oran invites the instincts of every animal in a valley into one body.
Creature-specific|The Maker of Exceptions|Inherited|A Tintinnel fry learns to strike the hour underwater. Outsiders can only listen.|Old Bronze, eldest of the shoal, can ring a drowned hour back to shore.
Fae|The Laughing Thorn|Court secret|Fold an invitation into a key.|Lady Briar hides a whole court in the space between an offer and its acceptance.
Divine|The Ear Above|Temples|Carry a prayer across a district in a breath.|Canon Asha lets a congregation answer a god’s prayer.
Folk|Aunt Nine Knots|Common|Tie a sailor’s sense of home into a sleeve.|Mender Lo keeps a village together by darning its oldest quilt.
Dream|Velvet Tide|Sleep lodges|Leave a blue door in a recurring dream.|Sleeper Jan makes safe passage between sleepers on opposite sides of an ocean.
Shadow|The Second Walker|Outlawed|Send your silhouette around a corner.|Nox lends shadows bodies for one night. They remember every order.
Illusion|Painted Iri|Common|Make a pebble smell like bread.|Vessa staged a false eclipse so convincing that the sea changed tides.
Alchemical|The Golden Stomach|Guilds|Distill rust into a sour orange dye.|Brother Flux brews antidotes to events, including coronations.
Time|The Patient Child|Forbidden|Make one falling drop wait for the next.|Edda grows spare centuries in bottles. A broken cork ages the nearest river.
Wild|The Unfinished Face|Wandering|Roll a seed on your tongue until it invents a flower.|Rill opens a clearing where a different law of the world changes each dawn.
Rune|Stone Tongue|Academies|Carve a verb into a tool to let it work alone.|Engraver Nesh can amend the oldest sentence carved into gravity.
Color|The Unseen Hue|Dye houses|Draw the blue from a bruise into a cloth.|Yali removed red from a battlefield. For one day nobody could bleed.
Sound|First Resonance|Common|Whistle a hairline crack shut.|The Low Choir sings two distant ports into the same note, allowing ships to cross between them.
`,
)

const lands = records(
  'Lands',
  ['name', 'x', 'y', 'icon', 'type', 'people', 'power', 'description', 'hook'],
  `
Eldervale|297|302|castle|Heartland|Billions|The Bread Parliament|Mills line the rivers that feed a lake the size of a galaxy. Every household gets a vote for each stranger it feeds through winter. In little Bellhaven, the price of supper is still a decent story.|A fisher hauls up a Tintinnel that rings thirteen times. See The Thirteenth Bell in Campaign.
Frostmere|601|92|mountain-snow|Polar continent|Nine clans|Glacier pilots|The ice moves a kingdom’s width each night. Pilots stake out tomorrow’s passes with blue lanterns while families sleep in sled houses.|One lantern is burning under the ice. A child inside the glacier is copying your gestures an hour early.
Varkhûl|968|318|flame|Volcanic empire|Twelve furnace cities|The Cinder Regent|Lava runs uphill to a court where the King of Hell has purchased a single square foot of mortal ground. By treaty, every cooled stone he stands upon joins his estate.|The Regent needs a dancer who can keep the King off both feet until dawn.
Sylvaris|138|89|trees|Great forest|A million canopy homes|The Root Assembly|Trees here can vote to relocate a road. Rain falls for ten minutes each afternoon and the oldest trees remember the world before its first funeral.|A street has walked off carrying the entire embassy. Its last vote was unanimous.
Sahruun|1013|76|sun|Dune kingdoms|Crowded oasis cities|The Sun Mint|Sunlight is coined at noon and spent after dusk. The poor meet in the illegal glow of fireflies while aristocrats dine through private summers.|Steal a sunrise back from a vault before an orchard of sleeping children freezes.
Vaelora|157|633|leaf|Living continent|Six wandering peoples|The host itself|At low tide this immense animal lifts its dripping feet and takes a step. Its people grow houses like orchids in the warm fur behind its ears.|The island is limping. A miners’ town has mistaken a sensitive nerve for a vein of silver.
High Kareth|582|635|mountain|Mountain continent|Forty citadels|The Passkeepers|At the Roof Market, caravans trade weather caught on the western slopes for grain grown in the east. The highest trail crosses the spine of a sleeping Elder God.|An avalanche has exposed an eyelid. The local monks need help finishing a lullaby before it opens.
Luneth|1018|602|gem|Crystal archipelago|Dreaming cities|The Violet Choir|Gardens of violet quartz keep the dreams of pilgrims in bloom. Ships dock here by putting their crews to sleep in perfect unison.|Every flower now contains the same dream of a door opening from the outside.
Gravenholt|347|107|skull|Citadel isle|The counted dead|The Undead Overlord|A census carved in bone gives every corpse a civic duty. Beneath the registry the old Overlord is fitting his voice to a thousand borrowed throats.|Find the one living registrar who can enter the Overlord’s own death.
Morrowglass|257|513|cpu|Research isle|Nine HYPER-intelligences|The Parallel Senate|Self-designing machines have built pocket suns, thought ferries and gardens immune to entropy. Their makers are still arguing over the definition of a person.|A ferry has applied for asylum. It claims its passengers are parts of its mind.
Aster Quay|694|467|anchor|Free port|A thousand crews|Harbor union|Ships cross universe-wide oceans by sailing through pairs of harbors tuned to the same note. Pilots here hear every arrival as a taste on the tongue.|A taste of ashes announces a port long lost to the Outervoids.
Quietreach|1137|470|shell|Refuge|Three fishing villages|Village elders|Peace holds under these green arches. Families make their living catching ordinary mullet and drying them on ropes over the sea.|A young sailor wants to map a route home that no pursuing fleet could follow.
Oathfall|355|733|tower-control|Cliff republic|Oathbound exiles|The Open Bench|Every promise becomes a physical step on the climb to the courthouse. Broken vows send showers of marble into the strait.|Someone has promised to marry the moon. The staircase is upsetting the tides.
The Last Choir|1104|730|eclipse|Basalt waste|None known|Silence|A succession of gods went here to confront Her. Their temples went dark one after another. Nothing that meets Her survives. Even the recording angels are gone.|Collect the prayers still circling offshore. Do not land.
Giltspur|1149|683|crown|Petty kingdom|One extended family|The infant queen|A queen elected at birth rules until her first word. Interpreters wield enormous influence and nursery rhymes count as political speeches.|The queen has started speaking in the language of crows. Find a translator before the council does.
Hearthreed|878|733|wheat|Pastoral island|Flourishing towns|The Grange|No disaster has yet reached these fertile shores. Each field is a family tree, bearing a new variety of fruit for every birth.|Judge a harvest contest where one entry has sprouted hundreds of unfamiliar names.
Red Narrows|1157|170|landmark|Canyon isle|Caravan guards|The Sand Judges|Two courts on opposite cliffs settle trade disputes by shouting across the ravine. The echo breaks ties.|Catch the creature that has learned to imitate a verdict.
Nacre Steps|830|149|shell|Pearl atoll|Seasonal divers|The Mother Divers|A staircase of oysters leads to an air pocket under the sea. Divers grow pearls around secrets they would rather forget.|A pearl split in the market. Now every buyer remembers the same murder.
Northneedle|823|37|snowflake|Polar shard|Uninhabitable|Glass blizzards|Storms of razored glass scour the rock to a perfect mirror every hour. Even machines last only minutes.|Read a distress call scratched in reverse from the other side before the next storm.
Lantern Cay|396|36|lamp|Tundra isle|A solitary keeper|The Beacon|The beacon burns with the light of stars already eaten by the Outervoids. Each year the keeper must turn down the flame.|Bring the keeper a new constellation in a sealed jar.
Hushpine|253|27|trees|Sacred grove|Sleeping pilgrims|Soft magic|A pair of pines shelters anyone too tired to keep going. The ground quietly grows whatever pillow they need.|A pilgrim has slept for a century. Deliver her first grandchild’s wedding invitation.
Brindle|41|183|paw-print|Forest isle|Animal republic|The Den Moot|Only animals own land. Humanoids may rent a little space by agreeing to serve as companions for a season.|Argue a boundary case between a badger and a migrating cloud of midges.
Saltfinger|29|491|anchor|Tidal crag|Smugglers|The Low Fleet|At high tide the crag disappears, leaving outlaw ships apparently anchored to the sky. Their holds contain banned colors.|Return a stolen shade of green before the spring migration loses its way.
Vinehook|47|745|leaf|Jungle cape|Reclusive brewers|The Ferment|An entire rain forest grows from the spilled contents of one bottle. Visitors leave slightly drunk on unfamiliar memories.|Tap the oldest vine for a sober account of the founding.
Kettleback|321|569|flask-conical|Hot springs|A hundred bathers|Healers|Medicinal pools move from hollow to hollow at night. Guests find cures by following the steam that smells like home.|A bath has cured a guest of being human. Track the pool before it cools.
Saffron Key|786|575|sun|Spice islet|Seven merchants|Cartel|Each flower in these gardens produces a single thread of tomorrow. Cooks use it to give diners a taste of their future.|A banquet has predicted seven incompatible endings to a wedding.
Ossuary of Ys|890|556|skull|Ossuary reef|No living settlers|Marrow-Dean Ess|The bones of extinct sea beasts knit together at dusk to rehearse their last migration. By dawn they always return.|One skeleton has brought back a living calf. Keep it away from collectors.
The Split|899|479|zap|Storm spires|Uninhabitable|Perpetual lightning|A bolt has been striking here since before time had a direction. Small forks sometimes strike yesterday instead.|Ground one fork to send a warning to a doomed expedition.
Ochre Crown|944|20|crown|Ruined island|Unknown|A sealed dynasty|Every doorway opens onto a smaller copy of the island. A succession of tiny rulers still sends out microscopic demands for tribute.|Negotiate a treaty under a magnifying lens.
The Fray|1163|32|orbit|Vanishing shore|Evacuees|The Outervoids|The edge of the world is being consumed here, one property at a time. First the soil lost its weight, then the sea lost its blue.|Rescue a town before the distance between its houses is eaten.
Wrenrock|36|24|feather|Wind outpost|Two watchkeepers|The Western Post|Mail leaves on the backs of swifts and returns in the handwriting of the wind. No one knows who pays the postage.|Follow a letter addressed to a place erased from every chart.
Mothrest|680|743|moon|Distant isle|Night shepherds|Moon guild|Silken tents rise each evening as moths settle on the warm rock. By day even the village flies away.|Guide the flock through a false dawn without losing the schoolhouse.
`,
)

const secrets = records(
  'Hidden',
  ['name', 'x', 'y', 'guide', 'description', 'hook'],
  `
Thimble|453|417|Ask a Bellhaven net mender|A hollow knob of stone holds the original mold for every harbor bell.|Cast a bell that rings only for your crew.
The Eighth Step|785|198|Trade a pearl to a blind diver|A stair rises from the tide only beneath bare feet.|Climb down to the air beneath the world.
Pollen Court|250|588|Follow a homesick bee|A flower-sized court hears appeals from the Root Assembly.|Petition for the return of the embassy.
The Unlit Wick|451|13|Ask the keeper on Lantern Cay|An unused star lies buried in the snow.|Find a vessel cold enough to carry it.
Inkblot|1037|704|Read a sleeping pilot’s palm|Here a ship can drop anchor in a dream and sail away awake.|Rescue the crew caught in a repeating nightmare.
Little Mercy|433|779|Feed a Passkeeper’s retired mule|A hut outside time offers one uninterrupted night of rest.|Leave a meal for whoever comes after you.
`,
)

const beasts = records(
  'Bestiary',
  ['name', 'home', 'kind', 'scale', 'description', 'hook'],
  `
Bellfin|0|Fish|Palm-sized|Its brass tail strikes the local hour. Fishers listen through the hull at night to tell home waters from a foreign tide.|One rings thirteen times at noon. Hum the last note and it points to a hidden bell.
Rimehart|1|Beast|Coach-sized|Six hooves spread its weight over thin ice. A new spire rises on its antlers for each traveler it saves.|It kneels beside an empty crevasse and refuses food. Listen for a voice in the ice.
Kilnback|2|Reptile|House-sized|This walking furnace incubates its eggs in molten stone. Its first breath each morning turns ash into rich soil.|Farmers have penned it in. Its mate is digging under the town.
Sirocco Plume|4|Serpent|Thirty paces|Its golden fans catch the heat above a caravan. It can cross a desert in the time it takes a coin to fall.|Offer a cold silver piece to ride the slipstream. Gold makes it dive.
Mournwood|3|Ancient|Grove-sized|A grieving forest braids itself into a walker to search for a missing tree. Each eye belongs to a different root.|Return a stolen sapling or convince a hundred eyes that a ship’s mast still has a good life.
Velvet Orrery|7|Insect|Handspan|Each moon on its wings marks a dream it has visited. Loose scales fall upward into the nearest sleeping mind.|Wake a host gently to release a moth trapped in a nightmare.
Ossyr, the Undead Overlord|8|Sovereign|Many bodies|His crown branches into every grave bearing a written name. He seeks a world where nobody can leave him, even by dying.|His herald offers the party a lost friend in return for a single signature on a blank census page.
Beaconcoil|10|Leviathan|Strait-long|Its forehead light lures lost ports toward passing ships. Whole coastlines move in its wake. Old captains leave it the first verse of every shanty.|It is drawing two rival cities together. Teach it a song about parting.
Pearlhush|11|Beast|Thumb-sized|A blue shore mouse hides inside its own last squeak, hardened into pearl. Children keep the discarded shells as earplugs.|A shell repeats a whispered plan at high tide. Find the mouse to hear the missing half.
Shearsong|12|Bird|Hawk-sized|Its beak cuts spoken promises from the air and lines a red nest with them. A severed vow no longer binds.|A magistrate wants a clutch destroyed. The nestlings know who broke the truce.
Azimuth Nine|9|HYPER-intelligence|Human avatar|A billion simulations tick behind a smiling brass face. Nine engineered the first bridge across universes and fears crossing it alone.|Escort the avatar over a footbridge it cannot model. A child built it from driftwood.
Nightgulp|29|Voidspawn|Lake-sized|The stars seen through its skin are still burning in swallowed skies. It hunts gaps between things and can close a mile in a bite.|Keep a continuous rope between the boats or lose the water that separates them.
Creasefoot|30|Construct|Pocket-sized|A letter folded into a hare grows legs when the writer loses courage. It can slip beneath a sealed door.|Catch one by offering a reply. Its belly holds an apology addressed to you.
Borough Stag|15|Insect|Hill-sized|Tenant villages pay this beetle in compost. Its antlers test the wind for news of fresh farmland.|Settle a rent dispute before the beetle takes flight with the harvest still outside.
Lady Reversal|12|Spirit|Human-sized|Her polished face shows the person you would be if you kept every promise. She wants to meet someone whose reflection matches.|She will return a stolen oath if allowed to wear your reflection for a day.
Rigging Mother|10|Leviathan|Fleet-sized|A white whale grows masts where wrecks have scarred her back. She ferries the shipwrecked but follows only the youngest voice aboard.|A rescued toddler keeps asking to go back for a toy.
Apiarch|3|Colony|Bear-sized|Thousands of bees assemble in the shape of an extinct bear. The oldest workers teach the new ones to growl.|Bring a rubbing of a paw print. They have forgotten how many toes to make.
Briar Vow|3|Beast|Wolf-sized|A rose opens in its coat whenever its pack accepts a new member. It guards even the graves of former companions.|A fresh bloom bears your scent. The pack expects help defending a den tonight.
Ribweaver|26|Undead|Cart-sized|It strings bridges of sinew between ribs of fallen giants. A plucked strand plays the last heartbeat of the dead.|Match the rhythm to cross. A false beat wakes the scaffolding.
Coalwick|2|Drake|Kitten-sized|It sleeps in cookfires and sneezes blue flame at bad ingredients. Its favorite meal is the black edge of bread.|A palace cook needs one to sniff out a poison that improves the flavor.
Abbot Underfoot|5|Mycelium|Knee-high|Every red cap along the trail is a different age of the same patient monk. The youngest tells the truth most bluntly.|Ask three ages for directions. Only the eldest remembers the road before the island turned.
Twicefisher|0|Bird|Arm-length|One pair of wings flies above water, the other below. Its dive opens a brief dry tunnel in the river.|Follow it to a drowned chapel. Bring something shinier than the key it guards.
Peachwake|26|Undead|Ship-length|A flowering skeleton swims through stone in search of the sea it remembers. The fruit tastes of ancient salt.|Plant a pit where the coast used to be to show it the way home.
Court of Eyes|13|Oracle|Peacock-sized|Each feather watches a different possible future. The bird is blind to the present and depends on a guide.|One by one its eyes are closing. Lead it offshore while a future remains.
Borrowface|20|Bird|Owl-sized|It wears the sleeping face of the person who most needs rest and takes their place at tedious meetings.|Two have appeared wearing the same king. Which meeting did he really attend?
Dunecleft|4|Predator|Wagon-sized|Its four heels drum loose sand into a liquid. It tracks the regular beat of marching feet from over the horizon.|Break cadence or lure it away with a rolling drum.
Swallowglass|24|Amphibian|Fist-sized|A clear stomach concentrates tomorrow’s light into a tiny scene. The frog can only predict things it might eat.|A princess appears in its belly beside a fly. Check the shrinking pools.
Halo Grazer|7|Beast|Tower-tall|It browses on high enchantments. Rings drifting down its neck sort spells by flavor and cast off bitter curses.|Coax it under a cursed bridge with a trail of sweet illusions.
Russet Regent|15|Guardian|Lion-sized|Where its mane sheds, summer ends. Orchard keepers welcome its slow circuit and dread a sudden sprint.|A frightened cub is racing toward the unripe fields. Find the sound that scared it.
Reedwing Maw|5|Reptile|Barge-sized|It fans its feathers to imitate tall river grass. Small birds riding its back whistle warnings in exchange for crumbs.|A suspiciously straight channel has opened through the reeds. Listen before rowing.
Locktide|17|Drifter|Door-sized|Keys grow at the ends of its tentacles as locked things sink. It cannot tell a prison from a treasure chest.|Trade a closed shell for a key. Beware what follows it up from the dark.
Dynasty Snail|28|Mollusk|Monumental|A royal tomb hardens onto its back every century. It crawls toward the birthplace of the youngest ruler inside.|Enter during the midday nap to recover a succession document before the next layer seals it.
Hearth of Ice|18|Construct|Giant|Only the lantern in its ribs is warm. A failed rescue machine, it embraces travelers until they freeze safely for transport.|Show it a painted hospital sign to make it release its passengers.
Tollram|6|Beast|Ox-sized|Each curl of its horn holds a thunderclap collected at a mountain pass. It loves a good argument and hates applause.|Challenge it to a debate to delay a storm. Let it have the last word.
Teaclaw|11|Construct|Saucer-sized|Shards from a seaside tea shop scuttle home each evening to serve their late owner’s regulars. The tea tastes like gossip.|Give it a missing handle and it will pour a memory of yesterday’s visitors.
Quillwake|22|Fish|Spear-length|It writes warnings in oily ink across the sea. Its alphabet predates ships and is still understood by reefs.|Translate a sentence before a swell erases the word for safe or deadly.
Tickdrone|9|Machine|Bee-sized|It pollinates mechanical orchards with spare seconds stolen from idle clocks. A swarm can make a day disappear.|Set a clock deliberately slow to lure a stolen afternoon back.
Forkhoof|6|Beast|Mule-sized|Each head remembers a different road. When they disagree the animal takes both, rejoining itself at the next inn.|Only one half arrived with the medicine. Trace the hoofprints backward.
Coral Rêve|17|Spirit|Human-sized|A reef grows a dancer once each century to choose a new anchorage. The final step becomes the foundation of a new reef.|Teach a step that ends outside the shipping lane.
Starhem|19|Ray|Sail-sized|It stitches holes in the night sky with a long luminous tail. Its underside charts the route to every missing star.|Help untangle it from the beacon without tearing open the sky.
Vesper Tread|0|Beast|Belfry-sized|An old herd carries the village bells of abandoned settlements. The matriarch stops each dusk where a town once stood.|Tonight she has stopped in a thriving market. Find what she knows before the last chime.
Indexipede|8|Construct|Hall-length|Each segment contains a forbidden book. It grows a new pair of legs every time a librarian bans another title.|Convince a censor to pardon one book so the creature will shed it.
Mr. Waning|31|Spirit|Tall as a pine|A slender crescent collects the pieces of moon left behind at dawn. He keeps no face for fear of being recognized by the sun.|Hide him until sunset and he will repay you with an extra hour of night.
Third Ember|24|Amphibian|Finger-length|Two eyes see heat. The third sees regret as a warm patch on the skin. It nests beside people who need forgiveness.|A whole colony is following a healer who claims never to have lost a patient.
Shardroll|7|Beast|Pony-sized|A crystal scale records each impact it survives. Curled into a ball it can replay all those blows as a chord.|Roll it very gently past a sleeping crystal garden.
Spore Prince|23|Amphibian|Cat-sized|The crown of mushrooms is the true ruler. It changes frogs each season, retaining a little more of their taste for flies.|Find a willing successor before the royal fungus settles on a visiting diplomat.
Ivory Fare|8|Undead|Swan-sized|Its hollow bones hold the final breath of anyone it ferries to the opposite bank. A living rider can breathe underwater for the crossing.|A breath has begun to sing. The owner may still be alive below.
Thornwake the Walker|5|World beast|Continental|Forests root in its mossy back and tides follow the pull of its many legs. It walks to keep a clutch of eggs warm beneath the ocean.|A single shiver means an egg is hatching. Move the coast towns to high ground.
Liftling|25|Cephalopod|Basket-sized|It traps warm spices in colored bladders to float from stall to stall. A sneeze sends it shooting backward.|Recover a stolen spice by following a trail of sneezing customers.
Votive Vixen|20|Spirit|Fox-sized|Each candle tail burns for someone waiting at home. When the last goes out she is free to sleep.|Protect one flame through a blizzard so a lost traveler can find it.
Old Pour|1|Giant|Mountain-sized|A river runs from his chin whenever he recalls his youth. The glacier pilots ration stories to keep the valleys dry.|Make him laugh before a sad anniversary floods the pass.
Lullhound|31|Guardian|Hound-sized|Dust from its wings softens the sharp edges of dreams. It bays only when a nightmare has left its sleeper.|Follow silent pawprints to a nightmare hiding inside a waking child’s drawing.
The Spare Minute|27|Anomaly|Human-shaped|It lives in the pause after lightning and before thunder. Sand runs up its throat whenever someone hesitates.|Decide quickly. It will keep an unfinished decision forever.
Spriglet|15|Bird|Acorn-sized|Its leaf wings drink sun until heavy with sugar. In autumn it buries itself and grows into a tree of singing nests.|A pocketful has mistaken a traveler’s coat for soil.
Hollow Mile|29|Voidspawn|Unmeasurable|It eats the interiors of things and leaves perfect exteriors. An emptied mountain sounds like a drum in the rain.|Map its path by tapping stones. The next meal is a crowded shelter.
Hearth Hermit|21|Ape|Broad as a cart|It carries a garden in a borrowed shell and speaks fluent sign with all ten toes. It distrusts people who wear boots.|Negotiate barefoot for the last cutting of a medicinal vine.
Pane Courser|18|Elemental|Horse-sized|A transparent gallop born from a glass storm. Its body refracts a rider into a dozen visible decoys.|Approach in total darkness so it cannot see itself and bolt.
Red Bastion|16|Crustacean|Fortress-sized|A mobile courthouse rides its shell. It molts whenever a judge knowingly lies and leaves the building stranded.|A judge has taken a bribe. Get everyone downstairs before the verdict.
Grumblewool|27|Elemental|Sheep-sized|A tiny thunderhead runs on lamb legs. It charges its fleece against the wind and discharges when petted.|Herd it with rubber gloves toward the grounded spire.
The Far Appetite|29|Outer intelligence|Beyond horizons|A fold in the Outervoids has learned to speak with the voices of consumed worlds. It asks what hunger feels like from the inside.|Offer it a description of fullness. Its first moment of doubt may buy a city time to escape.
`,
)

const campaign = records(
  'Campaign',
  ['name', 'home', 'kind', 'description', 'hook', 'outcome'],
  `
The Thirteenth Bell|0|Opening adventure · Levels 1–3|“At noon the fishing boats stop. Twelve clear notes ring from the catch in little Mina’s net. On the thirteenth, a drowned street rises in the harbor. Someone on it is knocking from inside a blue door.”|Ask each player who taught them to swim. Mina offers 25 gold and a place on her boat to bring her brother Tavi home. He went down the street with a hammer five minutes ago. Play the three scenes below in order.|Draw four tide marks. Fill one after each costly delay or failed check. At four the street sinks. Rescue by boat is still possible, but Ossyr learns the harbor’s note. Advance his threat once.
The fish market|0|Scene 1 · Investigation|A Tintinnel gasps among ordinary mullet. Net mender Jo recognizes the thirteenth note as the old ferry to Gravenholt. She offers a dry reed that lets one person breathe underwater for ten minutes.|Humming to the fish reveals a brass thread leading to the blue door. A DC 11 Nature or Performance check also calms the shoal, buying back one tide mark to spend later. A kind word to Jo reveals Thimble, where a replacement bell can be cast.|If the party misses the thread, Mina sees it when the next wave lifts the net. Jo warns that ringing the old bell again will open the route both ways.
Across the roofs|0|Scene 2 · Rescue|A wave topples the street. Tavi clings to a chimney. The knocking below continues. Two Nimmi mice are trying to drag a child’s coat out of the water.|Cross with a rope or boat, or try DC 12 Athletics or Acrobatics. Failure costs a tide mark and Tavi throws a line. Save the coat to find a census page naming every person in Bellhaven, including the party.|Tavi admits he struck the bell hoping to hear his late mother. She is the one knocking. He hands over his hammer.
The blue door|0|Scene 3 · Choice|Behind the door, Tavi’s mother holds a bronze clapper against her chest. An Ostevara is stitching her to the bell. She begs for one minute to say goodbye.|Play its heartbeat on the door or cut three strings with DC 12 Sleight of Hand. Failure brings a lunge. For four level 2 adventurers use AC 13, 22 HP, speed 30 ft, one bite +4 to hit for 1d6+2 piercing, or web one target within 20 ft, DC 12 Strength to escape restraint as an action. It flees at half health. Breaking the loom ends the fight.|Shatter the bell and mother fades, leaving a map to Aster Quay. Let her speak and she names the living registrar in Gravenholt, but advance Ossyr once. A bell cast on Thimble can close the route afterward. Mina pays either way.
The scale of Annihila|10|World primer|Centre-Point Annihila means Center Point of Annihilation. A cosmos fits the measure of this planet. A great lake spans a galaxy. Oceans hold universes. At the center of the chart the great whirlpool, the Axis, swallows every note but one.|These charts compress distance by sailing time. Crossing open water could take civilizations. Instead, sing a destination’s note at a tuned port, then sail through the answering wave. Charge one shared memory for an uncharted crossing. Ask what the crew forgets.|The HYPER-intelligences can design nearly anything, from pocket stars to engines that bend causality. Ask who controls access, what it costs and who lives with the consequences. A fisherman can spend his whole life two valleys from a miracle.
The five calamities|10|GM guide|Five independent threats advance at different rates. Quietreach and Hearthreed begin untouched. Let the party make real homes there before danger reaches them.|After a session, advance one relevant threat if its agents worked unopposed. Show the next omen in play. Undo a step when the party breaks the cause. Track each threat on this device using its own entry.|The third step changes a region. Leave distant shores time to react. A campaign can finish with a single village saved.
Ossyr returns|8|Calamity|The Undead Overlord needs a living signature to finish his census. His promise is simple. Nobody will ever have to say goodbye again.|The dead answer harbor bells. / Children are assigned burial trades. / Ossyr speaks through every named grave in Gravenholt.|Find registrar Fen and enter Ossyr as deceased. The dead get one night to choose whether to go.
The King of Hell arrives|2|Calamity|The King is buying a foothold with a treaty written on cooling lava. Every road into his expanding domain becomes a road out of Hell.|Coins blister in the hand. / The Regent invites the King to dance. / Hell gains a permanent gate in Varkhûl.|Challenge the sale before the Sand Judges. The deed predates the island it describes.
The Elder God stirs|6|Calamity|Every mountain is a vertebra of the dreamer Ulom. Entire realms are dreams. Waking means their destruction.|Stone begins to breathe. / A distant realm disappears for one heartbeat. / Ulom opens one eye and the nearest dream realm collapses.|Recover the missing bass note from Pharagos and teach the Passkeepers to sing the dream forward.
The descent of Her|13|Calamity|She is known only as Her. Nothing, including gods old or new, has ever survived an encounter. All evidence comes from what stopped reaching the rest of the world.|Prayers stop returning. / A constellation goes dark above the Last Choir. / The silence reaches the next shore.|Evacuate before contact. There is no eyewitness, saving throw or fight to win. Make the route and the time remaining clear to players.
The hungry Outervoids|29|Calamity|The Outervoids expand by devouring qualities of the world. Distance goes first, then difference, then the possibility of ever having existed.|Far bells sound close. / Every face on the Fray looks alike. / A harbor vanishes from all but the party’s memories.|Anchor the harbor in three independent memories and sing them into a bell before the last witness forgets.
`,
)
