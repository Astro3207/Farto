// StockingMimic.ash -- FKPrep + bulkFK and their helper trees, being lifted out of farto.ash.

import iotm.ash;
import preadventure.ash;

string highStat = "";
string lowStat = "";
int [string] chibiStats;
int radiosToUse;
int radiosToLeave;

record choicePair {
    int first;
    int second;
};

// Progress tracker -- prints "SM: phase: XXX" (mirrors UnderTheSea's step()) so an
// abort partway through a run is easy to place.
void step(string msg){
    print("SM: " + msg, "blue");
}

// ─── helpers used by FKPrep (verbatim from farto.ash) ────────────────────────

void monkeyPaw(string buffType){
    if (buffType == "meat"){
        foreach ef in $effects[Braaaaaains, Frosty, Let's Go Shopping!, covetous robbery, Low on the Hog, Leisurely Amblin']{
            if (to_int(get_property("_monkeyPawWishesUsed")) == 5)
                return;
            if (have_effect(ef) == 0)
                cli_execute("monkeypaw effect " + ef);
        }
    } else if (buffType == "familiar weight"){
        foreach ef in $effects[covetous robbery, Sweet Incentive, Down With Chow,Chow Downed, squirming like a toad, heavy petting, cute vision, meat puppet, Braaaaaains, frosty,sinuses for miles]{
            if (to_int(get_property("_monkeyPawWishesUsed")) == 5)
                return;
            if (have_effect(ef) == 0){
                cli_execute("monkeypaw effect " + ef);
            }
        }
    }
}
void chibiBuddy(){
    highStat = "";
    lowStat = "";

    foreach cstat in chibiStats {
        if (highStat == "" || chibiStats[cstat] > chibiStats[highStat])
            highStat = cstat;

        if (lowStat == "" || chibiStats[cstat] < chibiStats[lowStat])
            lowStat = cstat;
    }

    choicePair [string] raiseLow = {
        "chibiAlignment":     new choicePair(4,1),
        "chibiFitness":       new choicePair(1,1),
        "chibiIntelligence":  new choicePair(2,1),
        "chibiSocialization": new choicePair(3,1)
    };

    if (chibiStats[highStat] <= 5) {
   #     set_property("chibiChoice1", raiseLow[lowStat].first);
    #    set_property("chibiChoice2", raiseLow[lowStat].second);
        return;
    }

    choicePair [string] lowerHigh = {
        "chibiAlignment":     new choicePair(3,2),
        "chibiFitness":       new choicePair(4,2),
        "chibiIntelligence":  new choicePair(1,2),
        "chibiSocialization": new choicePair(2,2)
    };

    if (chibiStats[lowStat] >= 5) {
   #     set_property("chibiChoice1", lowerHigh[highStat].first);
   #     set_property("chibiChoice2", lowerHigh[highStat].second);
        return;
    }

    // -------------------------------
    // Transfer from highest to lowest
    // -------------------------------

    choicePair [string] transfer = {
        "chibiAlignment|chibiFitness": new choicePair(2,4),
        "chibiAlignment|chibiIntelligence": new choicePair(3,5),
        "chibiAlignment|chibiSocialization": new choicePair(1,5),

        "chibiFitness|chibiAlignment": new choicePair(3,4),
        "chibiFitness|chibiIntelligence": new choicePair(4,3),
        "chibiFitness|chibiSocialization": new choicePair(2,3),

        "chibiIntelligence|chibiAlignment": new choicePair(1,4),
        "chibiIntelligence|chibiFitness": new choicePair(3,3),
        "chibiIntelligence|chibiSocialization": new choicePair(4,5),

        "chibiSocialization|chibiAlignment": new choicePair(2,5),
        "chibiSocialization|chibiFitness": new choicePair(4,4),
        "chibiSocialization|chibiIntelligence": new choicePair(1,3)
    };

    string key = highStat + "|" + lowStat;

    if (transfer contains key) {
        set_property("chibiChoice1", transfer[key].first);
        set_property("chibiChoice2", transfer[key].second);
    }
}
void chibiHandling(){
    chibiStats["chibiAlignment"] = to_int(get_property("chibiAlignment"));
    chibiStats["chibiFitness"] = to_int(get_property("chibiFitness"));
    chibiStats["chibiIntelligence"] = to_int(get_property("chibiIntelligence"));
    chibiStats["chibiSocialization"] = to_int(get_property("chibiSocialization"));
    boolean balanced = true;
    foreach cstat in chibiStats
        balanced &= chibiStats[cstat] >= 4 && chibiStats[cstat] <= 6;

    // seed highStat / lowStat so the loop condition below is valid on the first check
    highStat = "";
    lowStat = "";
    foreach cstat in chibiStats {
        if (highStat == "" || chibiStats[cstat] > chibiStats[highStat])
            highStat = cstat;
        if (lowStat == "" || chibiStats[cstat] < chibiStats[lowStat])
            lowStat = cstat;
    }

    // infinite loop protection: hard cap on iterations, plus bail if chibiBuddy() picks no
    // move or a use() leaves the stats unchanged
    int chibiTries = 0;
    string lastStats = "";
    while (!balanced && chibiStats[highStat] > 5 && chibiStats[lowStat] < 5){
        chibiStats["chibiAlignment"] = to_int(get_property("chibiAlignment"));
        chibiStats["chibiFitness"] = to_int(get_property("chibiFitness"));
        chibiStats["chibiIntelligence"] = to_int(get_property("chibiIntelligence"));
        chibiStats["chibiSocialization"] = to_int(get_property("chibiSocialization"));
        balanced = true;
        foreach cstat in chibiStats
            balanced &= chibiStats[cstat] >= 4 && chibiStats[cstat] <= 6;

        if (balanced)
            break;

        string curStats = chibiStats["chibiAlignment"] + "," + chibiStats["chibiFitness"] + ","
            + chibiStats["chibiIntelligence"] + "," + chibiStats["chibiSocialization"];
        if (curStats == lastStats){
            print("chibiHandling: stats stuck at " + curStats + ", bailing", "red");
            break;
        }
        lastStats = curStats;
        chibiTries += 1;
        if (chibiTries > 10){
            print("chibiHandling: hit 10 iterations without balancing, bailing", "red");
            break;
        }

        chibiBuddy();
        if (get_property("chibiChoice1") == "0" || get_property("chibiChoice1") == ""){
            print("chibiHandling: chibiBuddy() found no move for " + curStats + ", bailing", "red");
            break;
        }
        use($item[ChibiBuddy&trade; (on)]);
        set_property("chibiChoice1","0");
        set_property("chibiChoice2","0");
    }
}
void campawayBuffs(){
    if (!get_property("getawayCampsiteUnlocked").to_boolean())
        return;
    if (get_property("_campAwayCloudBuffs").to_int() == 0){
        if (!cli_execute("campaway cloud") || get_property("_campAwayCloudBuffs").to_int() == 0)
            abort("Your head's not in the clouds, man.");
    }
    for (int i = get_property("_campAwaySmileBuffs").to_int(); i < 3; i++){
        if (!cli_execute("campaway smile") || get_property("_campAwaySmileBuffs").to_int() <= i)
            abort("We are not yet smiley.");
    }
}

void momBuff(){
    if (get_property("questS02Monkees") != "finished" || get_property("_momFoodReceived").to_boolean())
        return;
    string food = dayType() == 0 ? "critical" : "stats";
    effect buff = dayType() == 0 ? $effect[Mark of Candy Cain] : $effect[Cereal Killer];
    if (!cli_execute("mom " + food) || have_effect(buff) == 0)
        abort("Mother Murder Training Incomplete");
}

void prepBuffs(){
    foreach ef in $effects[benetton's medley of diversity, inigo's incantation of inspiration]{
        if (have_effect(ef) > 0)
            cli_execute("uneffect " + ef);
    }

    //fam weight
    foreach ef in $effects[Robot Friends,Healthy Green Glow,Chorale of Companionship,Human-Fish Hybrid,Whole Latte Love,Shortly Stacked,Thoughtful Empathy,Leash of Linguini,blood bond,Empathy,green Tongue,Man's Worst Enemy,Billiards Belligerence,You Can Really Taste the Dormouse,Kindly Resolve,Human-Machine Hybrid,Shrimpin' Ain't Easy,Over-Familiar With Dactyls,Loyal Tea,Warm Shoulders,One Foot Heavier,Work For Hours a Week,A Girl Named Sue,Panna Consideration,Loyal as a Rock,Candied Devil,Wildsun Boon,Only Dogs Love a Drunken Sailor,Best Pals,Heart of Green,Bestial Sympathy,Herder\, Bitter\, Fester\, Stranger,Party Soundtrack,Shortly Wired,Greased-Up Familiar,Crocodile Tear,Spiced Out,offhand remarkable,Greased-Up Familiar,Crocodile Tear,Familial Ties,Busker Do,Swimming Head]{
        if (mall_price(effect_to_item(ef)) > mall_price($item[pocket wish]) && ef.attributes != "nohookah")
            continue;
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        if (have_effect(ef) == 0)
            castEffect(ef);
    }
    if (have_effect($effect[Happy Salamander]) == 0){
        visit_url("showclan.php?whichclan=2047010939&action=joinclan&confirm=on");
        visit_url("clan_rumpus.php?action=click&spot=4&furni=1");
        visit_url("showclan.php?whichclan=" + get_property("homeClanID").to_int() + "&action=joinclan&confirm=on");
    }
    while (have_effect($effect[blue swayed]) < 45)
        use($item[pulled blue taffy]);
    while (have_effect($effect[Cold Hearted]) < 15)
        use($item[love song of icy revenge]);
    while (have_effect($effect[She Ate Too Much Candy]) < 20)
        use($item[Prunets]);
    //meat drop
    foreach ef in $effects[Incredibly Well Lit,Loded,Meet the Meat,Tubes of Universal Meat,Holiday Bliss,So You Can Work More...,Legendary Pasta Eyeball,Polka of Plenty,Swimming with Sharks,fat leon's phat loot lyric]{
        if (mall_price(effect_to_item(ef)) > mall_price($item[pocket wish]))
            continue;
        if (ef == $effect[Incredibly Well Lit] && dayType() == 0)
            continue;
        if (ef == $effect[Meet the Meat] && get_property("_clanFortuneBuffUsed") == "true")
            continue;
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        if (have_effect(ef) == 0)
            castEffect(ef);
    }
    cli_execute("gain meat drop 7 eff 12 turns");
    //item drop
    foreach ef in $effects[Steely-Eyed Squint,Spookyravin',Unbarking Dogs,One Very Clear Eye,Materiel Intel,Spitting Rhymes,Joyful Resolve,Lubricating Sauce,
        Crunching Leaves,Heart of Lavender,Eagle Eyes,Cybercrime Eyes,Ocelot Eyes,Spidercow Vision,Perceptive Pressure,
        Cupcake of Choice,Held Closer,Things Man Was Not Meant to Eat,Sea Seeing,Ermine Eyes,Wet and Greedy,I See Everything Thrice!,
        The Grass...  Is Blue...,Je Ne Sais Porquoise,Human-Penguin Hybrid,Unusual Perspective,Celestial Vision,
        Chief Executive Optimism,El Aroma de Salsa,Juiced and Jacked,Let's Go Shopping!,Eyes for Miles,Lantern-Charged,Heightened Senses,Sucrose-Colored Glasses,Dance of the Sugar Fairy]{
        if (mall_price(effect_to_item(ef)) > mall_price($item[pocket wish]))
            continue;
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)) && ef != $effect[Steely-Eyed Squint])
            continue;
        if (have_effect(ef) == 0)
            cli_execute(ef.default);
    }
    if (have_effect($effect[Spitting Rhymes]) == 0)
        cli_execute("loathingidol rhyme");
    while (have_effect($effect[Crying, Dying]) == 0)
        use($item[black tear]);
    //crit rate
    foreach ef in $effects[Berry Critical,Mark of Candy Cain,Invisible (20 Minutes Ago),Mariachi Moisture]{
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        if (have_effect(ef) == 0)
            cli_execute(ef.default);
    }
    //submoxie
    foreach ef in $effects[Wild and Westy!,Look At That Drunken Sailor Dance,Carol of the Thrills,Knowing Smile]{
        if (ef == $effect[wild and westy!] && get_property("_photoBoothEquipment").to_int() == 3)
            continue;
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        if (have_effect(ef) == 0)
            cli_execute(ef.default);
    }
    foreach ef in $effects[Bow-Legged Swagger,null afternoon]{
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)) && to_skill(ef) != $skill[Bow-Legged Swagger])
            continue;
        if (have_effect(ef) == 0)
            cli_execute(ef.default);
    }
    use ($item[fishy pipe]);
    //mus needs to be done later, shieldbutt may be able to do it
#    foreach ef in $effects[Puissant Pressure,Incredibly Hulking,Juiced Out,Gr8ness]{
#        if (have_effect(ef) == 0)
#            cli_execute(ef.default);
#    }
}


// cap - current for a preference that's either a plain daily counter or a "true"/"false"
// one-shot flag (to_int() chokes on the latter, so those are special-cased to 0/cap).
int prefFreeKillsLeft(string pref, int cap){
    string val = get_property(pref);
    if (val == "true")
        return 0;
    if (val == "false")
        return cap;
    return max(0, cap - to_int(val));
}

int [string] freeKillCap = {
    "_backUpUses": 11,
    "_cyberFreeFights": 10,
    "_snojoFreeFights": 10,
    "_neverendingPartyFreeTurns": 10,
    "_sealsSummoned": 10,
    "_bczSweatBulletsCasts": 13,
    "_gingerbreadMobHitUsed": 1,
    "_shatteringPunchUsed": 3,
    "_firedJokestersGun": 1,
    "_assertYourAuthorityCast": 3,
    "_clubEmTimeUsed": 5,
    "_interestingCoinHeads": 1,
    "_aprilBandTomUses": 3,
    "_glitchMonsterFights": 1,
    "_shadowBricksUsed": 13,
    "_gingerbreadCityTurns": 30,
    "_leafMonstersFought": 5,
    "_tiedUpFlamingLeafletFought": 1,
    "_brickoFights": 10,
    "_speakeasyFreeFights": 3,
    "_cargoPocketEmptied": 1,
    "_lynyrdSnareUses": 3,
    "_archSpadeDigs": 11,
    "_photocopyUsed": 1,
    "_molehillMountainUsed": 1
};
// Possession/class gate for the entries above that need one -- anything missing here is
// treated as always available (matches how weakMonstersLeft() doesn't gate those either).
boolean [string] freeKillGate = {
    "_backUpUses": have_item($item[backup camera]),
    "_cyberFreeFights": have_item($item[server room key]),
    "_snojoFreeFights": get_property("snojoAvailable").to_boolean(),
    "_neverendingPartyFreeTurns": (get_property("neverendingPartyAlways").to_boolean()
        || get_property("_neverendingPartyToday").to_boolean()) && get_property("_questPartyFair") != "finished",
    "_sealsSummoned": my_class() == $class[seal clubber],
    "_bczSweatBulletsCasts": have_skill($skill[BCZ: Sweat Bullets]),
    "_gingerbreadMobHitUsed": have_skill($skill[Gingerbread Mob Hit]),
    "_shatteringPunchUsed": have_skill($skill[Shattering Punch]),
    "_firedJokestersGun": have_item($item[The Jokester's gun]),
    "_assertYourAuthorityCast": have_skill($skill[Assert Your Authority]),
    "_clubEmTimeUsed": have_item($item[legendary seal-clubbing club]),
    "_interestingCoinHeads": have_item($item[interesting coin]),
    "_aprilBandTomUses": have_item($item[Apriling band quad tom]),
    "_glitchMonsterFights": have_item($item[\[glitch season reward name\]])
};

// Preliminary estimate of remaining free kills for the given leg ("leg1", "leg2", or "both"),
// read straight off the daily-cap preferences bulkFK/FKPrep already track. Cobb's Knob Treasury
// adventures (embezzler/bander runaways), Black Crayon Flower (chained relativity/Pocket
// Professor), and The Deep Machine Tunnels (machine elf) are real fights, not free kills, so
// they're deliberately left out of the tally.
int freeKillCount(string leg){
    int n;
    switch (leg) {
        case "both":
            if (dayType() == 0){
                foreach pref, cap in freeKillCap {
                    if (freeKillGate contains pref && !freeKillGate[pref])
                        continue;
                    n += cap;
                }
                if (have_skill($skill[just the facts]))
                    n += 15; // habitat recall + be gregarious, full-day guess
                if (have_item($item[combat lover's locket]))
                    n += 3;
                n += have_effect($effect[shadow affinity]) + 15;
                n += 27; // gregarious
                if (have_item($item[Everfull Dart Holster]))
                    n += 1;
                if (have_item($item[jurassic parka]))
                    n += 1;
                n += 5;  // trick-or-treat kid
                if (can_adventure($location[A Mob of Zeppelin Protesters]))
                    n += 5; // red zeppelin (glark cable)
                n += 2;  // tied-up flaming monstera / leaviathan (mall-price gated)
                n += 2;  // august cat day skills
                n += 1;  // paranormal ghost (rough -- can recur through the day)
                n += 1;  // eldritch tentacles
                if (have_item($item[envyfish egg]))
                    n += 1;
                if (have_item($item[shaking 4-D camera]))
                    n += 1;
                n += item_amount($item[mimic egg]); // dayType() == 1 only
            }
        case "currentLeg":
            foreach pref, cap in freeKillCap {
                if (freeKillGate contains pref && !freeKillGate[pref])
                    continue;
                n += prefFreeKillsLeft(pref, cap);
            }
            if (have_skill($skill[just the facts]))
                n += ((3 - to_int(get_property("_monsterHabitatsRecalled"))) * 5) + to_int(get_property("_monsterHabitatsFightsLeft"));
            n += to_int(get_property("beGregariousFightsLeft"));
            if (have_item($item[combat lover's locket]))
                n += max(0, 3 - get_property("_locketMonstersFought").split_string(",").count());
            if (dayType() == 1)
                n += have_effect($effect[shadow affinity]);
            if (have_item($item[Everfull Dart Holster]) && have_effect($effect[everything looks red]) == 0)
                n += 1;
            if (have_item($item[jurassic parka]) && have_effect($effect[everything looks yellow]) == 0)
                n += 1;
            if (contains_text(get_property("_trickOrTreatBlock"), "D"))
                n += 1;
            if (can_adventure($location[A Mob of Zeppelin Protesters]))
                n += max(0, 5 - to_int(get_property("_glarkCableUses")));
            if (get_property("_tiedUpFlamingMonsteraFought") == "false" && mall_price($item[tied-up flaming monstera]) < 15000)
                n += 1;
            if (get_property("_tiedUpLeaviathanFought") == "false" && mall_price($item[tied-up leaviathan]) < 15000)
                n += 1;
            if (get_property("_aug8Cast") == "false")
                n += max(0, 4 - to_int(get_property("_augSkillsCast")));
            if (get_property("questPAGhost") == "started"
                || (get_property("questPAGhost") == "unstarted"
                    && total_turns_played() >= to_int(get_property("nextParanormalActivity"))
                    && item_amount($item[almost-dead walkie-talkie]) > 0))
                n += 1;
            if (get_property("_eldritchTentacleFought") == "false" && to_int(get_property("eldritchTentaclesFought")) < 11)
                n += 1;
            if (item_amount($item[envyfish egg]) > 0)
                n += 1;
            if (item_amount($item[shaking 4-D camera]) > 0)
                n += 1;
            if (dayType() == 1)
                n += item_amount($item[mimic egg]);
            if (get_property("mimicBDay") == "true")
                n += available_amount($item[handheld allied radio]);
    }
    return n;
}

// ─── FREE-KILL PREP ──────────────────────────────────────────────────────────

void doSpleen(){
    foreach spl in $items[medicinal gruel, psilocyber mushroom, gleaming oyster egg,
        Party-in-a-Can&trade;, body spradium, Crimbeau de toilette,The Inquisitor's unidentifiable object]{
        if (have_effect(itemEffectNotes(spl).ef) > 0)
            continue;
        if (spl == $item[body spradium] && item_amount($item[body spradium]) == 0)
            continue;
        //700 is the estimated fam weight
        if (((numeric_modifier(itemEffectNotes(spl).ef,"Familiar Weight") * 27 * freeKillCount("both"))-mall_price(spl)) < ((700*27*4/2) - mall_price($item[Extrovermectin&trade;])/2))
            continue;
        chew(spl);
    }
}

item cheapestPasta(){
    int [item] pasta_prices;
    foreach it in $items[Frutti di Scatoletta,Pesto alla Marziano,Arrattabbattabiata,Orzo di Riso,Pasta Grimavera,Linguini Ubriacapa,Gnocci Domani,Formica e Pepe,Tubetto Gelatto]{
        pasta_prices[it] = mall_price(it);
    }
    item cheap_pasta;
    int lowest_value = 999999999;
    foreach it, value in pasta_prices {
        if (value < lowest_value) {
            lowest_value = value;
            cheap_pasta = it;
        }
    }
    return cheap_pasta;
}

int valueOfFamPot(item it) {
    int n;
    if (it == $item[Black and White Apron Meal Kit]){
        n = (10*27*freeKillCount("currentLeg") + (12 * get_property("valueOfAdventure").to_int()))/3 - mall_price(it);
    } else {
        n = (numeric_modifier(itemEffectNotes(it).ef,"familiar weight")*27*freeKillCount("currentLeg") + (averageAdventures(it) * get_property("valueOfAdventure").to_int()))/organSpace(it) - mall_price(it);
    }
    return n;
}

// A 1950 Vampire Vintner wine is on hand and carries the Wine-Befouled effect.
boolean vintnerWineReady(){
    return get_property("vintnerWineEffect") == "Wine-Befouled" && item_amount($item[1950 Vampire Vintner wine]) > 0;
}

void stripAllBuffs(){
    foreach ef in my_effects(){
        if ($effects[Shadow Affinity, On the Trail, Lucky!, Apriling Band Battle Cadence,
            Everything Looks Red, Everything Looks Yellow, Everything Looks Green,
            Apriling Band Patrol Beat] contains ef)
            continue;
        cli_execute("uneffect " + ef);
    }
}

void stomachWeight() {
    foreach fo in $effects[In the Depths, Sugar-Frosted Pet Guts, ratabunga\, dude!, Beefy Heart]{
        if (my_fullness() >= fullness_limit())
            break;
        if (have_effect(fo) > 0)
            continue;
        if (effect_to_item(fo) == $item[Black and White Apron Meal Kit]){
            if (valueOfFamPot($item[Black and White Apron Meal Kit]) < valueOfOrgan("liver"))
                continue;
            if (my_class() == $class[accordion thief])
                continue;
            retrieve_item($item[Black and White Apron Meal Kit]);
            if (my_class() == $class[seal clubber]){
                retrieve_item($item[cranberries]);
                visit_url("inv_use.php?which=3&whichitem=11472");
                visit_url("choice.php?whichchoice=1518&option=1&meal=0&ingredients0%5B%5D=672");
            } else if (my_class() == $class[pastamancer]){
                retrieve_item($item[philosopher's scone]);
                visit_url("inv_use.php?which=3&whichitem=11472");
                visit_url("choice.php?whichchoice=1518&option=1&meal=1&ingredients1%5B%5D=4956");
            }else
                abort();
        } else if (valueOfFamPot(effect_to_item(fo)) > valueOfOrgan("stomach")){
            eatsilent(1,effect_to_item(fo));
        }
    }
}

// Effect extenders on day 1 of ascensions, some nohookah food on day 2
void dieting(){
	if (dayType() == 0){
		if (my_inebriety() < inebriety_limit()){
            if (have_item($item[Bowl of Infinite Jelly]))
                put_closet($item[Bowl of Infinite Jelly]);
            if (have_effect($effect[Marked by the Don]) > 0 && have_skill($skill[disco nap]))
                use_skill($skill[disco nap]);
            stripAllBuffs();
            if (have_effect($effect[Shadow Affinity]) == 0)
                if (!user_confirm("dieting: Shadow Affinity fell off before the rollover-day binge. Continue?"))
                    abort();
            if (have_item($item[law of averages]))
                use($item[law of averages]);
            if (closet_amount($item[Bowl of Infinite Jelly]) > 0 && my_fullness() == fullness_limit()-1)
                take_closet($item[Bowl of Infinite Jelly]);
                if (get_property("_workshedItemUsed") == "false" && get_workshed() == $item[none]) {
                    stashgrab($item[portable mayo clinic]);
                    use($item[portable mayo clinic]);
                }
            while (my_fullness() < fullness_limit()){
                if (get_workshed() == $item[portable mayo clinic] && my_fullness() > 3 && my_inebriety() < inebriety_limit())
                    use($item[mayodiol]);
                if (get_property("legendaryNoodlesStomach") == 0){
                    eat (cheapestPasta());
                } else {
                    eat ($item[thyme jelly donut]);
                }
                if (have_effect($effect[jelly-coated insides]) > 0)
                    abort("uneffect jelly-coated insides");
                if (get_property("spiceMelangeUsed") == "false" && my_fullness() > 3 && my_inebriety() > 3)
                    use ($item[spice melange]);
                if (have_skill($skill[Sweat Out Some Booze]) && get_property("sweat").to_int() >= 25)
                    use_skill($skill[Sweat Out Some Booze]);
                if (get_property("mimicBDay") == "true" && my_fullness() == (fullness_limit() - 9)){
                    break;
                }
            }
            if (my_fullness() == fullness_limit() && get_property("_pantsgivingFullness").to_int() < 1){
                put_closet($item[leprecondo]);
                if (available_amount($item[pantsgiving]) == 0)
                    stashgrab($item[pantsgiving]);
                if (available_amount($item[pantsgiving]) > 0){
                    equip($item[pantsgiving]);
                    use_familiar($familiar[chest mimic]);
                    retrieve_item($item[dish of clarified butter]);
                    visit_url("inv_use.php?which=3&whichitem=9908");
                    run_combat();
                    run_choice(-1);
                    stripAllBuffs();
                    if (my_fullness() < fullness_limit())
                        eat(1,$item[thyme jelly donut]);
                }
                if (get_property("_pantsgivingFullness").to_int() < 2 && available_amount($item[pantsgiving]) > 0 && get_property("_pantsgivingCount").to_int() > 450){
                    equip($item[pantsgiving]);
                    use_familiar($familiar[chest mimic]);
                    retrieve_item($item[dish of clarified butter]);
                    visit_url("inv_use.php?which=3&whichitem=9908");
                    run_combat();
                    run_choice(-1);
                    stripAllBuffs();
                    if (my_fullness() < fullness_limit())
                        eat(1,$item[thyme jelly donut]);
                }
                take_closet($item[leprecondo]);
            }
        }
        if (get_property("_mimeArmyShotglassUsed") == "false"){
            if (my_inebriety() < inebriety_limit())
                drink($item[Temps Tempranillo]);
            else if (vintnerWineReady())
                drink($item[1950 Vampire Vintner wine]);
        }
        if (get_property("spiceMelangeUsed") == "false"){
            drink(inebriety_limit() - my_inebriety(), $item[Temps Tempranillo]);
            use($item[spice melange]);
        }
        eat(fullness_limit() - my_fullness(), $item[thyme jelly donut]);
        drink(max(0, inebriety_limit() - my_inebriety() - (vintnerWineReady() ? 1 : 0)), $item[Temps Tempranillo]);
        if (my_inebriety() < inebriety_limit() && vintnerWineReady())
            drink($item[1950 Vampire Vintner wine]);
	} else {
		stomachWeight();
        if (get_property("mimicBDay") == "true" && have_effect($effect[thanksgetting]) == 0){
            if (get_property("_thanksgettingFoodsEaten").to_int() == 0){
                use($item[sweet tooth]);
                use($item[distention pill]);
                use($item[Cuppa Voraci tea]);
                foreach it in $items[bread roll, candied sweet potatoes, cranberry cylinder, green bean casserole, mashed potatoes, mince pie, thanksgiving turkey, warm gravy,baked stuffing]{
                    eat(it);
                }
            }
            if (have_effect($effect[And the Winner is...]) == 0)
                drink($item[bottle of prize-winning rum]);
        }
	}
}

// Spend the day's three Mayam Calendar resonance rings. Guarded on _mayamSymbolsUsed being empty, so a second call is a no-op.
void useMayamRings(){
	if (get_property("_mayamSymbolsUsed") != "" || !have_item($item[Mayam Calendar]))
		return;
	use_familiar($familiar[chest mimic]);
	cli_execute("mayam rings vessel yam cheese explosion;"
		+ " mayam rings fur lightning eyepatch yam;"
		+ " mayam rings eye meat yam clock");
}

float optimalCandy(){
    float perCandyPrice = 100.0;
    float perPound = 27.0 * freeKillCount("both");
    int pounds = floor(perPound / (2.0 * perCandyPrice)) - 5;
    return pounds * pounds;
}

item candyPick(){
    foreach it in $items[]{
        if (it == $item[bag of many confections])
            continue;
        if (it.candy == true && mall_price(it) < 200 && item_amount(it) > 0){
            return it;
        }
    }
    foreach it in $items[]{
        if (it.candy == true && mall_price(it) <= 100){
            buy(it,(optimalCandy() - get_property("mimicCandiesFed").to_int()),100);
            return it;
        }
    }
    abort("Lmao you ran out of cheap candy");
    return $item[none];
}

void feedCandy(){
    while (get_property("mimicCandiesFed").to_int() < optimalCandy() || get_property("lastStockingMimicReset").to_int() != my_ascensions( )){
        int numFed = min(item_amount(candyPick()),max((optimalCandy() - get_property("mimicCandiesFed").to_int()),1));
        if (contains_text(visit_url("familiarbinger.php?action=binge&pwd=" + my_hash() + "&qty="+numFed+"&whichitem=" + candyPick().to_int()).to_string(),"quickly consumes")){
            if (get_property("lastStockingMimicReset").to_int() != my_ascensions( )){
                set_property("lastStockingMimicReset",my_ascensions( ));
                set_property("mimicCandiesFed",numFed);
            } else {
                set_property("mimicCandiesFed",get_property("mimicCandiesFed").to_int() + numFed);
            }
        } else {
            cli_execute("refresh all");
        }
    }
}

void volcanoBuff(){
    if (dayType() == 0 && !get_property("_infernoDiscoVisited").to_boolean()
        && can_adventure($location[The SMOOCH Army HQ])){
        cli_execute("maximize disco style");
        visit_url("place.php?whichplace=airport_hot&action=airport4_zone1");
        run_choice(-1);
    }
}

// -- Black Rose Garden (choice 1637) -------------------------------------------
// Every thing in the garden is a choice.php form: option 1 plus rgpoi/rgx/rgy/rgf.
// Walking around is client-side only, so posting a point's form interacts
// with it from anywhere. rgpoi indexes are renumbered after each action, so
// mafia's available_choice_extras() is re-read before every interaction.

string [int] roseLoot     = {0: "wine", 1: "bowl", 2: "incense"};
string [int] roseMonsters = {0: "flamingo", 1: "golem", 2: "ghost", 3: "angel", 4: "gnome"};
string [int] roseMisc     = {0: "fountain", 1: "chest"};

boolean inRoseGarden(string page){
    return contains_text(page, "name=whichchoice value=\"1637\"");
}

// Index into available_choice_extras() of the first point whose label starts
// with verb and names one of keys; -1 when there is none.
int roseFind(string verb, string [int] keys){
    foreach i, ce in available_choice_extras(){
        if (!ce.label.starts_with(verb)) continue;
        foreach k, key in keys
            if (contains_text(ce.label.to_lower_case(), key))
                return i;
    }
    return -1;
}

string roseInteract(int i){
    print("Rose garden: " + available_choice_extras()[i].label, "blue");
    return run_choice(available_choice_extras()[i].decision, available_choice_extras()[i].extras_joined);
}

boolean roseFountain(){
    string page = visit_url("campground.php?action=rosegarden");
    int misc = roseFind("Drink", roseMisc);
    if (misc < 0 || dayType() != 0)
        return false;
    if (mall_price($item[black rose pentacle]) >= mall_price($item[pocket wish]))
        return false;
    if (have_effect($effect[Lucky!]) > 0 || have_effect($effect[One Coin In a Fountain]) > 0)
        return false;
    roseInteract(misc);
    run_choice(3);
    return true;
}

void FKPrep(){
	step("phase: FKPrep start");
    if (dayType() == 0 && have_effect($effect[shadow affinity]) == 0){
        int peevp = pvp_attacks_left();
        if (peevp > 0 && count(current_pvp_stances( )) > 0) {
            cli_execute("PVP_MAB; unequip pants");
        }
    }
    if (get_auto_attack() == 0)
        aa("facsimile");
	if (get_property("_shadowAffinityToday") == "false")
		use($item[closed-circuit pay phone]);
    if (item_amount($item[black garden rose]) > 0)
        use($item[black garden rose]);
	step("phase: FKPrep dieting");
	if (my_inebriety() < inebriety_limit() || get_property("_mimeArmyShotglassUsed") == "false"){
		dieting();
	}
    if (get_property("_workshedItemUsed") == "false" && get_workshed() == $item[portable mayo clinic]) {
        if (have_item($item[Hell's Bell Choir]))
            use($item[Hell's Bell Choir]);
        else
            use($item[model train set]);
        stashreturn($item[portable mayo clinic]);

    }
    if (get_workshed( ) == $item[Hell's Bell Choir]){
        retrieve_item(25, $item[bag of many confections]);
        retrieve_item(25, $item[stomp box]);
    }
	set_property("script","FreeKill");
    retrieve_item($item[burning paper crane]);
    step("phase: 9 special buffs");
    if (item_amount($item[Bag o' Tricks]) == 0)
        stashgrab($item[Bag o' Tricks]);
    foreach ef in $effects[Robot Friends,Synthesis: Greed,Red in Tooth,Black Day,She Ate Too Much Candy,Always be Collecting,Sinuses For Miles,Loded,Healthy Green Glow,Shortly Stacked,Shortly Wired,steely-eyed squint,Human-Fish Hybrid,green Tongue,Human-Machine Hybrid,Warm Shoulders]{
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        if (ef == $effect[Red in Tooth] && get_property("mimicBDay") != "true")
            continue;
        if (buffCount() == 5 && !get_property("_bagOTricksUsed").to_boolean()
            && available_amount($item[Bag o' Tricks]) > 0)
            use(1, $item[Bag o' Tricks]);
        if (buffCount() == 5)
            volcanoBuff();
        if (buffCount() >= 10)
            break;
        if (have_effect(ef) == 0)
            cli_execute(ef.default);
    }
    if (get_property("mimicBDay") == "true"){
        int cocoaToUse = user_prompt("You have " + item_amount($item[cocoa of youth]) + " cocoa of youth. "
            + "Input how many you want to use. If you want to use more than what you have, abort and stock up now").to_int();
        if (cocoaToUse > 0)
            use(cocoaToUse, $item[cocoa of youth]);
        int vitaminsToUse = user_prompt("You have " + item_amount($item[vivian's vitamin]) + " vivian's vitamins. "
            + "Input how many you want to use. If you want to use more than what you have, abort and stock up now").to_int();
        if (vitaminsToUse > 0)
            use(vitaminsToUse, $item[vivian's vitamin]);
    }
    stashreturn($item[Bag o' Tricks]);
    step("phase: FKPrep buffs");
	useMayamRings();
    step("phase: FKPrep hidden temple");
    whitelist("Bonus Adventures from Hell");
	if (my_ascensions() != get_property("lastTempleAdventures").to_int()
		&& get_property("questM16Temple") == "finished"){
        set_property("betweenBattleScript","");
		use($item[stone wool]);
		set_property("choiceAdventure582", "1");
		set_property("choiceAdventure579", "3");
		adv1($location[The Hidden Temple]);
        set_property("betweenBattleScript","preadventure.ash");
		useMayamRings();
	}
    if (get_property("mimicBDay") == "true" && dayType() == 1){
        if (my_fullness() == (fullness_limit() - 9)){
            stomachWeight();
        }
    }
    doSpleen();
    if (my_spleen_use() == 3 || my_spleen_use() == 5)
        cli_execute("synthesize greed");
    if (item_amount($item[Bastille Battalion control rig]) > 0)
        cli_execute("bastille muscle gesture");
    if ($ints[7452,7454,7455,7456,7458,7462,7463,7464,7465,7466,7468,7471,7472,7474,7475,7476,7477,7478,7479,7480,7481,7482] contains augToday().to_int())
        castAugToday();
    if (have_effect($effect[Hammertime]) == 0)
        use($item[too legit potion]);
    effect[int] beretBuffs;
    if (dayType() == 0){
        beretBuffs[0] = $effect[joy];
        beretBuffs[1] = $effect[Whole Latte Love];
        beretBuffs[2] = $effect[Bureaucratized];
        beretBuffs[3] = $effect[Christmessy];
        beretBuffs[4] = $effect[\[1701\]Hip to the Jive];
    } else if (dayType() == 1){
        beretBuffs[0] = $effect[Optimist Primal];
        beretBuffs[1] = $effect[Beastly Flavor];
        beretBuffs[2] = $effect[Toothy Grin];
        beretBuffs[3] = $effect[Phairly Pheromonal];
        beretBuffs[4] = $effect[Souper Vengeful];
    }
    while (get_property("_beretBuskingUses").to_int() < 5){
        if (beretBuffs[get_property("_beretBuskingUses").to_int()] == $effect[\[1701\]Hip to the Jive])
            beretBusking("meat drop","Candied Teeth,Cool Catlike,Takin' It Greasy,Pharmaceutically Cool,Earthen Fist,Delayed Gratification,Work For Hours a Week,Stinking Cloud,Uncaged Power,Infernal Thirst");
        else
            beretBusking("15 familiar weight,meat drop",beretBuffs[get_property("_beretBuskingUses").to_int()].to_string());
    }
    if (dayType() == 0){
        momBuff();
        if (get_campground() contains $item[Witchess Set] && !get_property("_witchessBuff").to_boolean())
            cli_execute("witchess buff");
        campawayBuffs();
    }
	prepBuffs();
	monkeypaw("familiar weight");

	step("phase: FKPrep ChibiBuddy");
	// ChibiBuddy: wake it, chat once, then hand off to farto's chibiHandling.
	if (get_property("_chibiChanged") == "false"){
		if (item_amount($item[ChibiBuddy&trade; (off)]) > 0)
			use($item[ChibiBuddy&trade; (off)]);
		cli_execute("chibi chat");
		chibiHandling();
	}

	step("phase: FKPrep daily items");
	if (get_property("_glennGoldenDiceUsed") == "false" && have_item($item[Glenn's golden dice]))
		use($item[Glenn's golden dice]);
	while (get_property("_poolGames").to_int() < 3)
		cli_execute("pool 1");
	if (get_property("friarsBlessingReceived") == "false")
		cli_execute("friars blessing 2");
	if (get_property("_portableSteamUnitUsed") == "false")
		cli_execute("use portable steam unit");
	if (get_property("_madTeaParty") == "false")
		cli_execute("hatter filthy knitted dread sack");

	foreach ef in $effects[Flapper Dancin', Polka Face, Polka of Plenty,
		The Ballad of Richie Thingfinder, Earning Interest, Bet Your Autumn Dollar,
		Sweat Equity, Legendary Pasta Eyeball, Heart of Pink, Tingling Feeling,
		Disco Leer,Serendipity,Heart of White,Curiosity of Br'er Tarrypin]{
		if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
			continue;
        if (ef == $effect[Serendipity] && get_property("_augSkillsCast").to_int() >= 3)
            continue;
		if (have_effect(ef) == 0)
			castEffect(ef);
	}

	if (have_effect($effect[Do I Know You From Somewhere?]) == 0){
		if (item_amount($item[driftwood beach comb]) == 0)
			use($item[piece of driftwood]);
		cli_execute("beach head 10");
		cli_execute("combo 10");
	}
    foreach ef in $effects[familiar.enq, All Is Forgiven, loyal tea,Turkey-Friendly,Schroedinger's Anticipation,thanksgot,happy salamander]{
        if (have_effect(ef) > 0)
            continue;
        if (numeric_modifier(ef,"familiar weight") * 27 * freeKillCount("both") > mall_price($item[pocket wish])){
            cli_execute("genie effect " + ef);
        }
    }
    altFam($familiar[stocking mimic]);
    feedCandy();
	step("phase: FKPrep stash pops");
	// Stash-borrowed one-a-day item pops.
	foreach it in $items[defective Game Grid token, BittyCar MeatCar, Platinum Yendorian Express Card]{
		stashgrab(it);
		if (have_item(it))
			use(it);
		stashreturn(it);
	}

    if (get_property("questPAGhost") == "unstarted" && !have_item($item[protonic accelerator pack])
        && total_turns_played() >= get_property("nextParanormalActivity").to_int()){
        use($item[almost-dead walkie-talkie]);
    }
	step("phase: FKPrep codpiece");
	codpiece("none");
    retrieve_item(2, $item[tuesday's ruby]);
	codpiece("heartstone,blood cubic zirconia,baseball diamond,tuesday's ruby,tuesday's ruby");
}

// ─── bulkFK and helpers (verbatim from farto.ash, not yet refactored) ────────

// Standard free-kill farming stance used all over weakMonsters()/bulkFK()'s
// one-off monster kills: comma chameleon out, maximize for familiar weight
// with the eternity codpiece equipped (so its own familiar-weight bonus
// doesn't get maximized away). extraMax, if given, is appended to
// maxOverride as-is (e.g. ",-weapon" in seals()).

void mimicPrep(string extraMax){
    altFam($familiar[stocking mimic]);
    set_property("famEquipOverride","");
    set_property("maxOverride","familiar weight" + extraMax);
    if (baseballPlayers() < 9)
        set_property("acc2Override",", equip eternity codpiece");
    else
        set_property("acc2Override","");
    if (get_auto_attack() == 0)
        aa("facsimile");
}
void mimicPrep(){
    mimicPrep("");
}

void shorts(){
    mimicPrep();
    if (get_property("_cargoPocketEmptied") == "true")
        return;
    boolean[int] emptied;

    foreach i, s in split_string(get_property("cargoPocketsEmptied"), ",")
        emptied[to_int(s)] = true;
    set_property("offOverride",", 1000 bonus cursed magnifying glass");
    foreach id in $ints[646,191,306,250,30,490,612,317,448,267,47,143,425,402,589,579,136,299,220,428,235,265,363,452,383,666,443,568] {
        if (!emptied[id]) {
            main@preadventure( );
            cli_execute("cargo pick " + id);
            break;
        }
    }
    set_property("offOverride","");
    main@postadventure( );
}
void augustCat(){
    if (get_property("_aug8Cast") == false && to_int(get_property("_augSkillsCast")) < 4) {
        set_property("backOverride",", equip retrocape (heck kill)");
        main@preadventure( );
        use_skill($skill[Aug. 8th: Cat Day!]);
        main@postadventure( );
        set_property("_aug8Cast","true");
        set_property("backOverride","");
    }
}

void augustGolem(){
    if (get_property("_aug22Cast") == false && to_int(get_property("_augSkillsCast")) < 5) {
        main@preadventure( );
        buffML($monster[tooth golem]);
        use_skill($skill[Aug. 22nd: Tooth Fairy Day!]);
        main@postadventure( );
        set_property("_aug22Cast","true");
    }
}

void cyberzone() {
    while (to_int(get_property("_cyberFreeFights")) < 10) {
        location [monster] hackerZone = {
            to_monster(get_property("_cyberZone1Hacker")): $location[cyberzone 1],
            to_monster(get_property("_cyberZone2Hacker")): $location[cyberzone 2],
            to_monster(get_property("_cyberZone3Hacker")): $location[cyberzone 3]
        };
        mimicPrep();
        if (!contains_text(get_property("banishedPhyla"), "construct")) {
            set_property("hpAutoRecoveryTarget","0.25");
            cli_execute("recover hp");
            if (have_effect($effect[Coldform]) > 0)
                abort("Coldform not compatible with bluehat hacker, add contingincies");
            adv1($location[cyberzone 3], 0, "");
            continue;
        }
        // Adventure in whichever zone has the target hacker
        foreach mon in $monsters[greyhat hacker,greenhat hacker,redhat hacker,purplehat hacker] {
            if (hackerZone contains mon) {
                if (contains_text(get_property("banishedMonsters"), mon + ":Sea *dent") && get_property("_cyberFreeFights").to_int() < 10){
                    set_property("mainOverride",", equip monodent");
                    set_property("battleAction","skill sea *dent: throw a lightning bolt");
                    adv1($location[The spooky forest]);
                    return;
                } else {
                    set_property("mainOverride","");
                    set_property("battleAction","custom combat script");
                }
                adv1(hackerZone[mon], 0, "");
                break;
            }
        }
    }}
void shadowBoss(){
    if (get_property("rufusQuestTarget") == "shadow scythe" || get_property("rufusQuestTarget") == "shadow spire"){
        set_property("acc3Override",", equip congressional medal of");
        if (have_skill($skill[blood bubble])) {
            if (have_effect($effect[blood bubble]) == 0)
                use_skill($skill[blood bubble]);
            set_property("maxOverride","familiar weight");
            set_property("backOverride",", equip wicker slicker");
        } else{
            set_property("maxOverride","familiar weight");
            set_property("acc1Override",", equip Drunkula's ring of haze");
            set_property("backOverride",", equip wicker slicker");
        }
    }else if (get_property("rufusQuestTarget") == "shadow orrery"){
        if (have_effect($effect[bendin' hell]) == 0){
            foreach ef in $effects[Belch the Rainbow&trade;,Song of Sauce]{
                if (have_effect(ef) == 0)
                    cli_execute(ef.default);
            }
        }
        set_property("maxOverride","familiar weight");
        set_property("shirtOverride",", equip ultracolor");
    }
}
// Scope these caches to the two repeatable Rufus adventure setups.
void shadowRiftAdventure(string outfitProfile){
    string previousProfile = get_property("fartoShadowOutfitProfile");
    int started = now_to_int();
    try {
        set_property("fartoShadowOutfitProfile", outfitProfile);
        adv1($location[Shadow Rift (The Misspelled Cemetary)]);
    } finally {
        set_property("fartoShadowOutfitProfile", previousProfile);
        if (outfitProfile != "") fartoTiming("shadow_rift_" + outfitProfile, started);
    }
}

void shadowFountainAdventure(){
    string profile = get_property("questRufus") == "unstarted" ? "fountain" : "";
    shadowRiftAdventure(profile);
}

void shadowBossNCForce(){
    int started = now_to_int();
    try {
        NCforce(false);
        if (get_property("mimicBDay") == "true" && get_property("noncombatForcerActive") == "false"){
            if (radiosToUse == 0){
                radiosToUse = user_prompt("You have " + item_amount($item[handheld allied radio]) + " handheld allied radios. "
                + "Input how many you want to use. If you want to use more than what you have, abort and stock up now").to_int();
                radiosToLeave = item_amount($item[handheld allied radio]) - radiosToUse;
            }
            if (item_amount($item[handheld allied radio]) > radiosToLeave)
                cli_execute("alliedradio misc sniper");
        }
    } finally {
        fartoTiming("shadow_boss_nc_force", started);
    }
}

void shadowRealmFK(boolean bossLoop){
    altFam($familiar[stocking mimic]);
    if (get_auto_attack() == 0)
        aa("facsimile");
    if (!contains_text(get_property("maxOverride"),"familiar"))
        set_property("maxOverride","familiar weight");
    if (get_property("acc2Override") != ", equip sheriff badge"){
        if ((get_property("_baseballInnings").to_int() < 3 && baseballPlayers() < 9) || contains_text(get_property("baseballTeam"),"768"))
            set_property("acc2Override",", equip eternity codpiece");
        else
            set_property("acc2Override","");
    }
    if (get_property("questRufus") == "step1") {
        use($item[closed-circuit pay phone]);
        shadowFountainAdventure();
    }
    if (get_property("questRufus") == "unstarted")
        use($item[closed-circuit pay phone]);
    if (get_property("questRufus") == "started" && get_property("rufusQuestType") == "items"){
        retrieve_item(3,to_item(get_property("rufusQuestTarget")));
    } else if (have_effect($effect[shadow affinity]) > 0){
        if (get_property("_douseFoeUses").to_int() < 3 && !contains_text(get_property("acc3Override"),"congressional medal")){
            if (available_amount($item[Flash Liquidizer Ultra Dousing Accessory]) == 0)
                retrieve_item($item[Flash Liquidizer Ultra Dousing Accessory]);
            set_property("acc3Override",", equip Flash Liquidizer Ultra Dousing Accessory");
        } else if (contains_text(get_property("acc3Override"),"Flash Liquidizer"))
            set_property("acc3Override","");
        if (to_int(get_property("_batWingsSwoopUsed")) < 11)
            set_property("backOverride",", equip bat wings");
        if (available_amount($item[snowman-enchanting tophat]) > 0 && get_property("_snowmanHatPlaceUsed").to_int() < 3){
            set_property("hatOverride",", equip snowman-enchanting tophat");
            if (available_amount($item[legendary acorndion]) > 0 && can_equip($item[legendary acorndion])
                && get_property("_seadentWaveZone") == "Shadow Rift (The Misspelled Cemetary)"
                && !contains_text(get_property("legendaryAcornsPlanted"),"Shadow Rift:SEA_FRUIT"))
                set_property("mainOverride", ", equip legendary acorndion");
            else
                set_property("mainOverride", "");
        }
        else if (have_effect($effect[fishy]) < 1020 && my_class() == $class[seal clubber])
            set_property("mainOverride",", equip monodent");
        else
            set_property("mainOverride","");
        adv1($location[Shadow Rift (The Misspelled Cemetary)]);
        set_property("hatOverride","");
    } else {
        if (bossLoop) shadowBossNCForce();
        else NCforce(false);
        string outfitProfile;
        if (get_property("rufusQuestType") == "entity"){
            if (get_property("shirtOverride") != ", equip jurassic parka (dilophosaur)"){
                if (to_int(get_property("_spikolodonSpikeUses")) < 5){
                    set_property("shirtOverride",", equip jurassic parka (spikolodon)");
                } else {
                    set_property("shirtOverride","");
                }
            }
            if (to_int(get_property("_mcHugeLargeAvalancheUses")) < 3)
                set_property("offOverride",", 1000 bonus mchugelarge left ski");
            if (get_property("noncombatForcerActive") == "true" || get_property("encountersUntilSRChoice").to_int() == 0){
                set_auto_attack(0);
                shadowBoss();
                string target = get_property("rufusQuestTarget");
                if ($strings[shadow scythe,shadow spire] contains target)
                    outfitProfile = "shell";
                else if (target == "shadow orrery")
                    outfitProfile = "orrery";
                else if ($strings[shadow cauldron,shadow matrix,shadow tongue] contains target)
                    outfitProfile = "other";
            }
        }
        shadowRiftAdventure(outfitProfile);
        set_property("backOverride","");
        set_property("offOverride","");
        set_property("shirtOverride","");
        set_property("acc1Override","");
    }
    if (get_property("questRufus") == "step1") {
        use($item[closed-circuit pay phone]);
        altFam($familiar[stocking mimic]);
        shadowFountainAdventure();
    }
    if (get_property("_shadowAffinityToday") == false)
        use($item[closed-circuit pay phone]);
    set_property("shirtOverride","");
    set_property("acc3Override","");
    set_property("backOverride","");}
void shadowRealmFK(){ shadowRealmFK(false); }

void sandworm(){
    mimicPrep();
    if (available_amount($item[Apriling band quad tom]) == 0)
        cli_execute("breakfast.ash");
    if (get_property("_aprilBandTomUses").to_int() < 3){
        while (to_int(get_property("_aprilBandTomUses")) < 3 && available_amount($item[Apriling band quad tom]) > 0){
            mimicPrep();
            main@preadventure( );
            cli_execute("aprilband play quad tom");
            run_combat();
            main@postadventure( );
        }
    }
}
void archaeologist(){
    if (to_int(get_property("_archSpadeDigs")) < 11 && can_adventure($location[A Mob of Zeppelin Protesters])){
        if (my_location() == $location[none])
            set_location($location[the red zeppelin]);
        if (my_location() != $location[the red zeppelin]){
            if (get_property("zeppelinProgress").to_int() >= 6){
                set_property("mainOverride",", equip legendary seal-clubbing club");
                if ($monster[ron "The Weasel" copperhead].base_hp > highHPTarget())
                    set_property("backOverride",", equip retrocape (heck kill)");
            } else {
                set_property("mainOverride","");
                set_property("backOverride","");
            }
            set_property("acc1Override",",bonus mafia pointer");
            if (to_int(get_property("_glarkCableUses")) < 5) {
                retrieve_item(5,$item[glark cable]);
                adv1($location[the red zeppelin]);
            } else
                abort("Ran out of glarks to charge spade");
            set_property("acc1Override","");
            set_property("backOverride","");
        }
        mimicPrep();
        main@preadventure( );
        use($item[Archaeologist's Spade]);
        main@postadventure( );
    }
}

// skipClub: Club 'Em Back in Time costs most of the drops, so sandworms save it.
boolean looseFK(boolean skipClub, boolean allowRiftFinishers){
    if (get_property("shirtOverride") == ", equip jurassic parka (dilophosaur)")
        set_property("shirtOverride","");
    if (get_property("mainOverride") == ", equip legendary seal-clubbing club"
        || get_property("mainOverride") == ", equip The Jokester's gun"
        || get_property("mainOverride") == ", equip Fourth of May Cosplay Saber")
        set_property("mainOverride", "");
    if (get_property("acc3Override") == ", equip " + $item[Lil' Doctor&trade; bag])
        set_property("acc3Override", "");
    set_property("maxOverride","familiar weight");
    if (have_effect($effect[everything looks red]) == 0){
        set_property("maxOverride","familiar weight, equip everfull dart holster");
        print ("FK is bullseye");
        return true;
    }
    if ((my_basestat($stat[submoxie]) - 62500) > BCZcost("SweatBulletsCasts") && get_property("_bczSweatBulletsCasts").to_int() < 13){
        set_property("maxOverride","familiar weight, equip eternity codpiece");
        print ("FK is sweat");
        return true;
    }
    if (get_property("_gingerbreadMobHitUsed") == "false"){
        print ("FK is gingerbread");
        return true;
    }
    if (get_property("_shatteringPunchUsed").to_int() < 3){
        print ("FK is shattering");
        return true;
    }
    if (have_effect($effect[everything looks yellow]) == 0){
        set_property("shirtOverride",", equip jurassic parka (dilophosaur)");
        print ("FK is jurassic acid");
        return true;
    }
    if (get_property("_firedJokestersGun") == false){
        print ("FK is jokester's gun");
        set_property("mainOverride", ", equip The Jokester's gun");
        return true;
    }
    if (get_property("_clubEmTimeUsed").to_int() < 5 && !skipClub){
        print ("FK is club em back in time");
        set_property("mainOverride", ", equip legendary seal-clubbing club");
        return true;
    }
    if (allowRiftFinishers && have_effect($effect[Shadow Affinity]) == 0){
        item saber = $item[Fourth of May Cosplay Saber];
        if (available_amount(saber) > 0 && can_equip(saber) && get_property("_saberForceUses").to_int() < 5){
            print("FK is saber");
            set_property("mainOverride", ", equip Fourth of May Cosplay Saber");
            return true;
        }
        item bag = $item[Lil' Doctor&trade; bag];
        if (available_amount(bag) > 0 && can_equip(bag) && get_property("_chestXRayUsed").to_int() < 3){
            print("FK is Chest X-Ray");
            set_property("acc3Override", ", equip " + bag);
            return true;
        }
        if (item_amount($item[replica bat-oomerang]) > 0 && get_property("_usedReplicaBatoomerang").to_int() < 3){
            print("FK is replica bat-oomerang");
            return true;
        }
    }
    if (get_property("_partialTombstonesUsed").to_int() < 11 && mall_price($item[statuary chunk]) < 4000){
        print ("FK is partial tombstone");
        set_property("maxOverride","familiar weight");
        int n = 11 - get_property("_partialTombstonesUsed").to_int();
        retrieve_item(n,$item[partial tombstone]);
        return true;
    }
    if (get_property("_shadowBricksUsed").to_int() < 13){
        print ("FK is shadow brick");
        set_property("maxOverride","familiar weight");
        int n = 13 - get_property("_shadowBricksUsed").to_int();
        retrieve_item(n,$item[shadow brick]);
        return true;
    }
    if (item_amount($item[interesting coin]) > 0 && get_property("_interestingCoinHeads") == "false"){
        print("fk is interesting coin");
        set_property("maxOverride","familiar weight");
        return true;
    }
    if (get_property("_assertYourAuthorityCast").to_int() < 3){
        print ("FK is assert");
        set_property("maxOverride","familiar weight");
        set_property("offOverride",", equip sheriff pistol");
        set_property("acc1Override",", equip sheriff moustache");
        set_property("acc2Override",", equip sheriff badge");
        return true;
    }
    return false;
}
boolean looseFK(boolean skipClub){
    return looseFK(skipClub, false);
}
boolean looseFK(){
    return looseFK(false);
}

void DMachine(){
    set_property("subscript","looseFK");
    retrieve_item(1,$item[drum machine]);
    main@preadventure( );
    use($item[drum machine]);
    if (current_round() > 0)
        run_combat();
    main@postadventure( );
}

boolean inLineup(int id){
    foreach i, mon in baseballLineup()
        if (mon == id.to_string())
            return true;
    return false;
}

// Codpiece slot the baseball diamond is mounted in, or 0 if it isn't mounted.
int diamondSlot(){
    matcher CodSlot = create_matcher($item[baseball diamond] + " mounted in slot #(\\d)", visit_url("inventory.php?action=docodpiece"));
    return CodSlot.find() ? CodSlot.group(1).to_int() : 0;
}

// Take the baseball diamond out of the codpiece so later fights can't change the lineup.
void unmountDiamond(){
    int CodSlot = diamondSlot();
    if (CodSlot > 0){
        visit_url("choice.php?whichchoice=1588&option=2&which=" + CodSlot);
        cli_execute("refresh inv");
    }
}

// The Glacier of Jerks doesn't update baseballTeam, so re-read it from the baseball
// diamond's description: unmount it from the codpiece, view it, mount it back.
void refreshBaseballTeam(){
    item diamond = $item[baseball diamond];
    int CodSlot = diamondSlot();
    if (CodSlot == 0){
        visit_url("desc_item.php?whichitem=" + diamond.descid);   // not mounted, so it's in inventory
        return;
    }
    visit_url("choice.php?whichchoice=1588&option=2&which=" + CodSlot);
    visit_url("desc_item.php?whichitem=" + diamond.descid);
    visit_url("inventory.php?action=docodpiece");
    visit_url("choice.php?whichchoice=1588&option=1&which=" + CodSlot + "&iid=" + diamond.to_int());
    cli_execute("refresh inv");
}

void prebaseballD(){
    if (!contains_text(get_property("baseballTeam"),"1139")){
        clearOverrides();
        string sub = get_property("subscript");
        set_property("subscript","prebaseball");
        if (periledLocations()[$location[The Glacier of Jerks]] == false)
            codpiece("heartstone,blood cubic zirconia,baseball diamond,peridot of peril,tuesday's ruby");
        if (have_effect($effect[Dis Abled]) == 0)
            use($item[devilish folio]);
        int fights = 0;
        refreshBaseballTeam();
        while (!contains_text(get_property("baseballTeam"),"1139")){
            mimicprep();
            set_property("acc2Override",", equip eternity codpiece");
            int n = 13-get_property("_shadowBricksUsed").to_int();
            retrieve_item(n,$item[shadow brick]);
            retrieve_item(10, $item[waffle]);
            if (fights >= 10)
                abort("prebaseballD: Vivian still not on the baseball team after 10 Glacier fights");
            if (get_property("_shadowBricksUsed").to_int() >= 13)
                abort("prebaseballD: no shadow bricks left for Vivian");
            set_property("offOverride", contains_text(get_property("trackedMonsters"),"Vivian Vibrian Vumian Varr:McHugeLarge Slash") ? "" : ", equip mchugelarge left pole");
            set_property("acc3Override",", equip " + timeBadge());   // Glacier fights need the time cop badge
            main@preadventure();
            if (!buffML($monster[Vivian Vibrian Vumian Varr]))
                abort();
            adv1($location[The Glacier of Jerks]);
            fights++;
            refreshBaseballTeam();
        }
        set_property("subscript", sub);
    }
    if (contains_text(get_property("baseballTeam"),"1139"))
        baseballD();
    else
        abort("vivian didn't get inserted into baseball");
	codpiece("heartstone,blood cubic zirconia,baseball diamond,tuesday's ruby,tuesday's ruby");
    clearOverrides();
}

void lastInningPrep(){
    if (dayType() != 1 || get_property("_baseballInnings").to_int() != 2)
        return;
    if (!inLineup(1139))
        prebaseballD();
    else if (inLineup(1139) && baseballPlayers() == 9)
        unmountDiamond();
}

// One Glacier of Jerks fight toward the day's 5 Use the Force (a weakMonsters pick).
void finishSaber(){
    set_property("mainOverride",", equip Fourth of May Cosplay Saber");
    mimicprep();
    set_property("acc2Override",", equip eternity codpiece");
    if (!contains_text(get_property("trackedMonsters"),"Vivian Vibrian Vumian Varr"))
        set_property("offOverride",", equip mchugelarge left pole");
    if (have_effect($effect[Dis Abled]) == 0)
        use($item[devilish folio]);
    retrieve_item(10, $item[waffle]);
    set_property("acc3Override",", equip " + timeBadge());
    buffML($monster[Vivian Vibrian Vumian Varr]);
    adv1($location[The Glacier of Jerks]);
    set_property("mainOverride","");
    set_property("offOverride","");
    set_property("acc2Override","");
}

void resCheck(string str){
    if (numeric_modifier(pearls[str].ele_res) < 18)
        cli_execute("gain 18 " + pearls[str].ele_res);
    if (numeric_modifier(pearls[str].ele_res) < 18)
        abort(pearls[str].ele_res + " is below 18");
}

void underwaterBaseball(){
    mimicPrep();
    resCheck("bar");
    set_property("acc3Override",", equip " + timeBadge());
    if (get_property("_curveballFightsLeft").to_int() == 0 && looseFK()){
        set_property("subscript","looseFK");
        set_property("acc1Override",", equip mafia pointer");
        if (get_property("_baseballInnings").to_int() < 3 && baseballPlayers() < 9)
            set_property("acc2Override",", equip eternity codpiece");
        adv1($location[The Dive Bar]);
        if (baseballPlayers() >= 8)
            prebaseballD();
    } else if (get_property("_curveballFightsLeft").to_int() > 0){
        set_property("backOverride",", equip retrocape (heck kill)");
        adv1($location[The Dive Bar]);
    }
    set_property("acc1Override","");
    set_property("backOverride","");
    set_property("acc2Override","");
    set_property("acc3Override","");
}

boolean pearloP1Done(){
    foreach str in $strings[anemone,trench,bar]{
        if (get_property(pearls[str].donePref) == "false")
            return false;
    }
    return true;
}

// Fishy pipe, Wet Willied, and a way to breathe underwater: Driving Waterproofly
// from the Asdon Martin, else whichever potion has the cheaper ingredient (both
// potions are untradeable, so they get crafted). Callers still fall back to
// SCUBA gear if none of the three effects landed.
void underwaterPrep(){
    if (get_property("_fishyPipeUsed") == "false")
        use($item[fishy pipe]);
    if (have_effect($effect[Wet Willied]) == 0)
        use($item[willyweed]);
    if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) > 0)
        return;
    if (get_workshed() == $item[Asdon Martin keyfob (on ring)] && get_fuel() >= 37)
        cli_execute("asdonmartin drive waterproofly");
    if (have_effect($effect[driving waterproofly]) > 0)
        return;
    if (create(1, $item[tempura air]))
        use($item[tempura air]);
}

void earlyBaseball(){
    // Innings 1-2 are the tippler pitches. Inning 3 (lastInningPrep) leaves
    // _curveballMonster stale at "Mer-kin tippler", so don't chase curveballs past inning 2.
    while (get_property("_baseballInnings").to_int() < 2
            || (get_property("_baseballInnings").to_int() == 2
                && get_property("_curveballMonster") == "Mer-kin tippler"
                && get_property("_curveballFightsLeft").to_int() > 0)){
        if (get_property("_curveballFightsLeft").to_int() == 0){
            if (dayType() != 1 || baseballPlayers() < 7 || get_property("_baseballInnings").to_int() > 2)
                return;
            step("phase: early baseball");
            underwaterPrep();
            if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
                set_property("pantsOverride",", equip really nice swim");
            int fights = 0;
            while (!inLineup(768)){
                if (fights >= 5)
                    abort("earlyBaseball: no Mer-kin tippler after 5 Dive Bar fights");
                mimicPrep();
                if (!looseFK())
                    abort("earlyBaseball: no loose free kill left for the tippler");
                resCheck("bar");
                set_property("subscript","looseFK");
                set_property("acc2Override",", equip eternity codpiece");
                set_property("backOverride",", equip retrocape (heck kill)"); 
                set_property("acc3Override",", equip " + timeBadge());
                equip($slot[acc3], timeBadge());
                buffML($monster[mer-kin tippler]);
                adv1($location[The Dive Bar]);
                fights++;
            }
            set_property("subscript","");
            prebaseballD();
        }
        int fights = 0;
        while (get_property("_curveballFightsLeft").to_int() > 0){
            if (fights >= 6)
                abort("earlyBaseball: curveball kills not used up after 6 Dive Bar fights");
            mimicPrep();
            if (!get_property("_locketMonstersFought").contains_text("1462")){
                set_property("backOverride",", equip retrocape (heck kill)");
                main@preadventure();
                cli_execute("reminisce Frozen Bag of Tortellini");
                main@postadventure();
            } else {
                resCheck("bar");
                if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
                    set_property("pantsOverride",", equip really nice swim");   // prebaseballD() cleared it
                set_property("backOverride",", equip retrocape (heck kill)");
                set_property("acc3Override",", equip " + timeBadge());
                adv1($location[The Dive Bar]);
                fights++;
            }
        }
    }
    lastInningPrep();   // after the loop so a restart at innings 2 still preps
    set_property("pantsOverride","");
    set_property("backOverride","");
    set_property("acc1Override","");
    set_property("acc2Override","");
    set_property("acc3Override","");
    set_property("shirtOverride","");
}

void pearloP1(){
    underwaterPrep();
    if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
        set_property("pantsOverride",", equip really nice swim");
    banishFish();
    if (get_auto_attack() == 0)
        aa("facsimile");
    equip($slot[acc1],$item[mafia pointer finger ring ]);
    set_property("acc1Override",", bonus mafia pointer finger");
    if (numeric_modifier("Critical Hit Percent") < 100)
        abort("can't guarantee critical hit");
    if (((get_property("_baseballInnings").to_int() < 3 && baseballPlayers() >= 7) || get_property("_curveballFightsLeft").to_int() > 0) && get_property("_shadowBricksUsed").to_int() < 13) {
        set_property("FKRunEligible","false");
        underwaterBaseball();
    } else if (looseFK(pearloP1Done())){
        if (get_property("_baseballInnings").to_int() < 3 && baseballPlayers() < 9)
            set_property("acc2Override",", equip eternity codpiece");
        set_property("acc3Override",", equip " + timeBadge());
        set_property("subscript","looseFK");
        foreach str in $strings[anemone,trench,bar,sandworm]{
            if (str == "anemone" || str == "trench")
                set_property("FKRunEligible","true");
            else
                set_property("FKRunEligible","false");
            if (str == "sandworm"){
                DMachine();
                break;
            }
            if (get_property(pearls[str].donePref) == "false"){
                resCheck(str);
                altFam($familiar[stocking mimic]);
                adv1(pearls[str].loc);
                break;
            }
        }
    }
    set_property("shirtOverride","");
    set_property("pantsOverride","");
    set_property("acc1Override","");
}
void pearloP2(){
    underwaterPrep();
    banishFish();
    foreach str in $strings[deepests,reef]{
        if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
            set_property("backOverride", ", equip Elf Guard SCUBA tank");
        if (crystalLocation(copyTarget) != $location[none]){
            adv1(crystalLocation(copyTarget));
            break;
        } else if (get_property(pearls[str].donePref) == "false" || str == "reef"){
            if (get_property("famEquipOverride") == ", equip miniature crystal ball"
                && crystalMonster(pearls[str].loc) != $monster[none]){
                string other = (str == "deepests") ? "reef" : "deepests";
                if (crystalMonster(pearls[other].loc) == $monster[none])
                    str = other;
            }
            resCheck(str);
            adv1(pearls[str].loc);
            break;
        }
    }
    set_property("backOverride","");
}
void pearloP3(){
    underwaterPrep();
    banishFish();
    foreach str in $strings[reef,bar,anemone,trench]{
        if (str != "bar" && get_property("acc3Override") != ", equip backup camera")
            continue;
        if (get_property(pearls[str].donePref) == "false" || str == "trench" || (str == "bar" && get_property("acc3Override") != ", equip backup camera")){
            resCheck(str);
            adv1(pearls[str].loc);
            break;
        }
    }
}
void gingerbread(boolean reuseOutfit){
    set_property("acc3Override",", equip " + timeBadge());
    if (get_property("gingerbreadCityAvailable") == false){
        if (get_property("_gingerbreadCityToday") == false)
            use($item[counterfeit city]);
    }
    int cityTurns = get_property("_gingerbreadCityTurns").to_int();
    if (cityTurns < 30){
        int cigarettes = max(1, 30 - cityTurns - (cityTurns < 10 ? 1 : 0) - (cityTurns < 20 ? 1 : 0));
        if (item_amount($item[gingerbread cigarette]) < cigarettes)
            retrieve_item(cigarettes, $item[gingerbread cigarette]);
        if (item_amount($item[gingerbread cigarette]) == 0)
            abort("Gingerbread Upscale needs a cigarette before adventuring.");

        mimicPrep(", -equip mobius ring");
        if (dayType() == 1){
            set_property("offOverride",", equip april shower thoughts shield");
            if (!reuseOutfit)
                set_property("savedGingerbreadMaximizer", "");
        }
        try {
            if (dayType() == 1)
                set_property("tgwh_gingerbreadOutfitActive", "true");
            adv1($location[Gingerbread Upscale Retail District]);
        } finally {
            if (dayType() == 1)
                set_property("tgwh_gingerbreadOutfitActive", "false");
        }
        if (dayType() == 1 && get_property("_gingerbreadCityTurns").to_int() == 10)
            set_property("savedGingerbreadMaximizer", "");
    }
    if (contains_text(LastAdvTxt(),"almost midnight") || get_property("_gingerbreadCityTurns").to_int() == 19){
        adv1($location[Gingerbread Civic Center]);
        set_property("savedGingerbreadMaximizer", "");
    }
    set_property("offOverride","");
}

void habitatRecall(){
    if (item_amount($item[spooky putty sheet]) == 0 && get_property("spookyPuttyCopiesMade").to_int() < 5)
        stashgrab($item[spooky putty sheet]);
    while (to_int(get_property("_monsterHabitatsRecalled")) < 3 || to_int(get_property("_monsterHabitatsFightsLeft")) > 0 || get_property("beGregariousFightsLeft").to_int() > 0){
        banishFish();
        set_property("subscript","replacing");
        if (copyTarget == $monster[sausage goblin] && to_int(get_property("_monsterHabitatsFightsLeft")) == 0 && to_int(get_property("_monsterHabitatsRecalled")) < 3){
            mimicPrep();
            set_property("offOverride",", 1000 bonus kramco");
            set_property("acc1Override",",bonus mafia pointer");
            underwaterPrep();
            if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
                set_property("backOverride", ", equip Elf Guard SCUBA tank");
            cli_execute("preadventure");
            adv1($location[The Briniest Deepests]);
            set_property("offOverride","");
            set_property("acc1Override","");
            set_property("backOverride", "");
        } else if (to_int(get_property("_monsterHabitatsFightsLeft")) == 0 && to_int(get_property("_monsterHabitatsRecalled")) < 3){
            mimicPrep();
            main@preadventure();
            cli_execute("reminisce " + copyTarget);
            main@postadventure();
        }
        while (to_int(get_property("_monsterHabitatsFightsLeft")) > 0 || get_property("beGregariousFightsLeft").to_int() > 0 || crystalLocation(copyTarget) != $location[none]){
            mimicPrep();
            set_property("famEquipOverride","");
            if (((get_property("_monsterHabitatsFightsLeft").to_int() == 1 || get_property("beGregariousFightsLeft").to_int() == 1) && crystalMonster(my_location()) == $monster[none]) || crystalLocation(copyTarget) != $location[none]){
                if (!have_familiar($familiar[stocking mimic])){
                    use_familiar($familiar[cocoabo]);
                    set_property("famOverride","cocoabo");
                }
                set_property("famEquipOverride",", equip miniature crystal ball");
            } else
                set_property("famEquipOverride","");
            if (get_auto_attack() == 0)
                aa("facsimile");
            pearloP2();
            if (item_amount($item[Spooky Putty monster]) > 0){
                mimicPrep();
                set_property("famEquipOverride","");
                main@preadventure();
                use($item[Spooky Putty monster]);
                main@postadventure();
            }
            if (item_amount($item[spooky putty sheet]) > 0 && get_property("spookyPuttyCopiesMade").to_int() >= 5)
                stashreturn($item[spooky putty sheet]);
        }
        set_property("offOverride","");
        set_property("acc1Override","");
    }
    if (item_amount($item[spooky putty sheet]) > 0)
        stashreturn($item[spooky putty sheet]);
    set_property("subscript","");
}
void backup(){
    while (to_int(get_property("_backUpUses")) < 11){
        set_property("subscript","replacing");
        if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
            set_property("backOverride",", equip Elf Guard SCUBA tank");
        if (to_monster(get_property("lastCopyableMonster")) != copyTarget){
            abort("trying to backup to not " + copyTarget);
        }
        mimicPrep();
        if (get_property("beGregariousFightsLeft").to_int() > 0){
            if (have_skill($skill[Meteor Lore]) && get_property("_macrometeoriteUses").to_int() < 10){
                set_auto_attack(7290);
                set_property("acc3Override","");
            } else if (available_amount($item[Powerful Glove]) > 0 && get_property("_powerfulGloveBatteryPowerUsed").to_int() <= 90){
                set_auto_attack(7326);
                set_property("acc3Override",", equip Powerful Glove");
            }else{
                aa("facsimile");
                set_property("acc3Override",", equip backup camera");
            }
        } else {
            aa("facsimile");
            set_property("acc3Override",", equip backup camera");
            if (have_effect($effect[everything looks purple]) == 0)
                set_property("offOverride",", 1000 bonus roman candel");
        }
        if (to_int(get_property("_mimicEggsObtained")) < 11 && $familiar[chest mimic].experience > 100 && to_monster(get_property("lastCopyableMonster")) == copyTarget){
            set_property("famOverride","chest mimic");
            set_property("maxOverride","familiar weight");
            if ((have_effect($effect[driving waterproofly]) + have_effect($effect[Pneumatic]) + have_effect($effect[Pumped Stomach])) == 0)
                set_property("backOverride",", equip Elf Guard SCUBA tank");
            set_property("acc3Override",", equip backup camera");
            set_property("offOverride",", 1000 bonus McHugeLarge left pole");
            adv1($location[the dive bar]);
            set_property("offOverride","");
            set_property("acc3Override","");
        } else {
            pearloP3();
            set_property("offOverride","");
        }
    }
    set_property("acc3Override","");
    set_property("backOverride","");
    set_property("subscript","");
}
// Fights left of m in the mimic egg; mimicEggMonsters reads "id:count,id:count".
int eggFightsLeft(monster m){
    foreach i, entry in split_string(get_property("mimicEggMonsters"), ","){
        string [int] part = split_string(entry, ":");
        if (count(part) == 2 && part[0].to_int() == m.to_int())
            return part[1].to_int();
    }
    return 0;
}

// D2: fight every monster stored in the mimic egg that is a free fight (FREE attribute).
void mimicEgg(){
    if (dayType() != 1)
        return;
    boolean [monster] stored;
    foreach i, entry in split_string(get_property("mimicEggMonsters"), ","){
        string [int] part = split_string(entry, ":");
        if (count(part) == 2)
            stored[part[0].to_int().to_monster()] = true;
    }
    foreach m in stored {
        if (!contains_text(m.attributes, "FREE"))
            continue;
        while (item_amount($item[mimic egg]) > 0 && eggFightsLeft(m) > 0){
            int before = eggFightsLeft(m);
            mimicPrep();
            main@preadventure( );
            cli_execute("c2t_megg fight " + m);
            run_combat();
            cli_execute("postadventure");
            if (eggFightsLeft(m) >= before){
                print("mimicEgg: " + m + " egg count didn't drop, moving on.", "red");
                break;
            }
        }
    }
}
void faxing(){
    if (get_property("_photocopyUsed") == false){
        whitelist("Temporary");
        visit_url("clan_viplounge.php?action=faxmachine&whichfloor=2");
        visit_url("clan_viplounge.php?preaction=receivefax&whichfloor=2");
        if (get_property("clubEmNextWeekMonster") == "")
            set_property("mainOverride",", equip legendary seal clubbing club");
        if (item_amount($item[photocopied monster]) > 0){
            mimicPrep();
            main@preadventure( );
            use($item[photocopied monster]);
        }
        set_property("mainOverride","");
    }
}
// Locket fights used today. split_string("") yields one empty entry, so "" is checked first.
int locketFought(){
    string fought = get_property("_locketMonstersFought");
    return fought == "" ? 0 : count(split_string(fought, ","));
}

// Reminisce copy targets until the day's cap: all 3 on dayType 0, 2 on dayType 1
// so one is left for the Pocket Professor lecture in postadventure's spendAdv().
void reminisce() {
    foreach mon in $monsters[Frozen Bag of Tortellini,Sausage goblin,black crayon golem, black crayon spiraling shape]{
        if (locketFought() >= 3 || locketAvailable() == 0)
            break;
        if (get_property("_locketMonstersFought").contains_text(mon.to_int()))
            continue;
        if (mon == $monster[frozen bag of tortellini] && have_effect($effect[coldform]) > 0)
            set_property("backOverride",", equip retrocape (heck kill)");
        mimicPrep();
        main@preadventure( );
        cli_execute("reminisce " + mon);
        main@postadventure();
        set_property("backOverride","");
    }
}
void seals(){
    while (get_property("_sealsSummoned").to_int() < 10 && my_class() == $class[seal clubber]){
        int n = get_property("_sealsSummoned").to_int();
        retrieve_item((10-n),$item[seal-blubber candle]);
        mimicPrep(",-weapon");
        set_property("mainOverride"," ");
        cli_execute("equip gnawed-up dog bone");
        main@preadventure( );
        use($item[figurine of a wretched-looking seal]);
    }
    set_property("mainOverride","");
}

boolean safeToFK(monster m){
    print(m + " HP will be " + m.base_hp);
    print("Icicle damage is " + estimatedIceDamage());
    print ("Monster HP must be above " + lowHPTarget());
    print ("Monster HP must be below " + highHPTarget());
    if (m == $monster[none]){
        set_property("offOverride","");
        return false;
    }
    if (m.base_hp > highHPTarget()){
        set_property("offOverride",", 1000 bonus april shower thoughts shield");
        return false;
    }
    set_property("offOverride","");
    if (m.base_hp > lowHPTarget())
        return true;
    if (buffML(m))
        return true;
    if (m.base_hp <= lowHPTarget())
        return false;
    else
        return true;
}

// The single protonic ghost that haunts each almost-dead walkie-talkie zone, so
// the ghost fight can be run through safeToFK() like the rest. Ordered as on the
// Protonic accelerator pack wiki page; $monster[none] for an unrecognised zone.
monster ghostFor(location loc){
    monster [location] ghost = {
        $location[The Spooky Forest]:         $monster[The Headless Horseman],
        $location[The Haunted Kitchen]:       $monster[The Icewoman],
        $location[Cobb's Knob Treasury]:      $monster[The ghost of Ebenoozer Screege],
        $location[The Haunted Conservatory]:  $monster[The ghost of Lord Montague Spookyraven],
        $location[The Old Landfill]:          to_monster("the ghost of Vanillica \"Trashblossom\" Gorton"),
        $location[The Smut Orc Logging Camp]: $monster[The ghost of Richard Cockingham],
        $location[The Haunted Gallery]:       $monster[The ghost of Waldo the Carpathian],
        $location[The Haunted Wine Cellar]:   $monster[The ghost of Jim Unfortunato],
        $location[The Overgrown Lot]:         $monster[the ghost of Oily McBindle],
        $location[The Skeleton Store]:        $monster[boneless blobghost],
        $location[Madness Bakery]:            $monster[the ghost of Monsieur Baguelle],
        $location[Inside the Palindome]:      to_monster("Emily Koops, a spooky lime"),
        $location[The Icy Peak]:              $monster[the ghost of Sam McGee]
    };
    if (ghost contains loc)
        return ghost[loc];
    return $monster[none];
}

// Make sure a walkie-talkie ghost report is live (forcing one with the item if
// the pack's own timer is up but nothing's pending yet) and return its zone.
// $location[none] if we can't get a report. Guarded on questPAGhost so the item
// is only ever burned once per report.
location walkieGhost(){
    if (get_property("questPAGhost") == "unstarted" && !have_item($item[protonic accelerator pack])){
        retrieve_item($item[almost-dead walkie-talkie]);
        use($item[almost-dead walkie-talkie]);
    }
    if (get_property("ghostLocation") != "")
        return to_location(get_property("ghostLocation"));
    return $location[none];
}

// The ordered weaklings, flaming leaflets -> tied-up leaviathan (leaviathan
// deliberately last). Returns the first still-outstanding fight, or "done".
// checkHP applies safeToFK() -- available AND chip-safe (buffML'ing when it can),
// skipping any that can't be made safe. checkHP == false is the "delay is used
// up" pass: availability only, HP be damned, just finish the free kills. The
// item-summon fights look their representative monster up by name -- fix the
// strings if a lookup misses.
string pickWeakling(boolean checkHP){
    if (!checkHP)
        set_property("offOverride","");
    if (to_int(get_property("_vibratingDemonsDefeated")) < 7 && get_workshed( ) == $item[Hell's Bell Choir]
        && (!checkHP || safeToFK($monster[vibrating demon])))
        return "vibrating demon";
    if (to_int(get_property("_aprilBandTomUses")) < 3
        && available_amount($item[Apriling band quad tom]) > 0
        && (!checkHP || safeToFK($monster[giant sandworm])))
        return "sandworm";
    // Vivian is barely tougher than a sandworm; the Glacier fights spend the Saber's Forces.
    if (dayType() == 1 && get_property("_saberForceUses").to_int() < 5
        && available_amount($item[Fourth of May Cosplay Saber]) > 0)
        return "saber";
    if (to_int(get_property("_lynyrdSnareUses")) < 3
        && (!checkHP || safeToFK(to_monster("Lynyrd"))))
        return "lynyrd";
    if ((to_int(get_property("_glarkCableUses")) < 5 || to_int(get_property("_archSpadeDigs")) < 11)
        && can_adventure($location[A Mob of Zeppelin Protesters])
        && (!checkHP || safeToFK(to_monster("red snapper"))))
        return "zeppelin";
    if (contains_text(get_property("_trickOrTreatBlock"), "D")
        && (!checkHP || safeToFK(to_monster("vandal kid"))))
        return "trickortreat";
    if (get_property("_cargoPocketEmptied") != "true"
        && (!checkHP || safeToFK($monster[batrat])))
        return "shorts";
    if (get_property("_aug8Cast") == "false"
        && get_property("_augSkillsCast").to_int() < 4
        && (!checkHP || safeToFK($monster[black cat])))
        return "augustCat";
    if (to_int(get_property("_speakeasyFreeFights")) < 3
        && (!checkHP || safeToFK(to_monster("traveling hobo"))))
        return "speakeasy";
    if (to_int(get_property("_brickoFights")) < 10
        && (!checkHP || safeToFK($monster[BRICKO ooze])))
        return "BRICKO";
    if ((get_property("questPAGhost") == "started" || (get_property("questPAGhost") == "unstarted"
        && total_turns_played() >= to_int(get_property("nextParanormalActivity")) && get_property("ghostLocation") != ""))
        && (!checkHP || safeToFK(ghostFor(walkieGhost()))))
        return "ghost";
    if ((to_int(get_property("_leafMonstersFought")) < 5
            || get_property("_tiedUpFlamingLeafletFought") == "false")
        && (!checkHP || safeToFK($monster[flaming leaflet])))
        return "leaflet";
    return "done";
}

// Three-tier pick:
//  1. the ordered weaklings, full criteria (available + chip-safe, buffML if needed)
//  2. nothing safe -> burn delay turns on gingerbread, then pearl P1, and hope the
//     passive-damage / ML picture shifts before we come back around
//  3. delay used up -> take the ordered weaklings again with the HP criteria off,
//     just finishing whatever free kills are still outstanding
string fightPicker(){
    string pick = pickWeakling(true);
    if (pick != "done")
        return pick;

    if (to_int(get_property("_gingerbreadCityTurns")) < 30)
        return "gingerbread";
    set_property("backOverride",", equip retrocape (heck kill)");
    return pickWeakling(false);
}

// Put the standard mimic free-kill combat gear on NOW -- run the same maximize
// preadventure.ash does before a fight -- so my_buffedstat() / ML read what the
// fight will actually use. Without this, fightPicker() decides on pre-maximize
// stats and safeToFK()'s HP math is wrong the moment preadventure swaps gear.
// (This settles the surface stance only; underwater picks still shift once you
// dive, and the per-pick overrides -- shield, weapon, hat -- are applied later.)
void settleStance(){
    set_property("offOverride","");
    mimicPrep();
    main@preadventure( );
}

void snowman(){
    if (get_property("snojoAvailable") != "true" || to_int(get_property("_snojoFreeFights")) >= 10)
        return;
    if (my_inebriety() > inebriety_limit())
        abort("Finish snowman free fights before overdrinking.");
    int savedAutoattack = get_auto_attack();
    string [string] saved;
    foreach pref in $strings[subscript,maxOverride,famOverride,acc1Override]
        saved[pref] = get_property(pref);
    try {
        step("phase: weakMonsters snowman");
        set_property("subscript","weakling");
        if (get_property("snojoSetting") == "NONE"){
            int mode = 1;
            if (mall_price($item[ice rice]) >= max(mall_price($item[ancient medicinal herbs]),mall_price($item[iced plum wine])))
                mode = 2;
            else if (mall_price($item[iced plum wine]) > mall_price($item[ancient medicinal herbs]))
                mode = 3;
            visit_url("place.php?whichplace=snojo&action=snojo_controller");
            run_choice(mode);
        }
        int attempts = 0;
        while (to_int(get_property("_snojoFreeFights")) < 10){
            if (attempts++ >= 30)
                abort("Snowman free-fight attempt limit reached.");
            mimicPrep(", -equip June cleaver, -equip Kramco Sausage-o-Matic");
            set_auto_attack(0);
            int turns = total_turns_played();
            int fights = to_int(get_property("_snojoFreeFights"));
            if ((!adv1($location[The X-32-F Combat Training Snowman])
                    && to_int(get_property("_snojoFreeFights")) <= fights)
                || current_round() > 0 || handling_choice())
                abort("Unfinished snowman encounter.");
            if (total_turns_played() != turns)
                abort("A turn was spent in the snowman; stopping.");
        }
    } finally {
        set_auto_attack(savedAutoattack);
        foreach pref, value in saved
            set_property(pref,value);
    }
}

void neverendingParty(){
    if ((get_property("neverendingPartyAlways") != "true" && get_property("_neverendingPartyToday") != "true")
        || get_property("_questPartyFair") == "finished" || to_int(get_property("_neverendingPartyFreeTurns")) >= 10)
        return;
    if (my_inebriety() > inebriety_limit())
        abort("Finish NEP free fights before overdrinking.");
    string [string] saved;
    foreach pref in $strings[subscript,maxOverride,famOverride,choiceAdventure1322,choiceAdventure1324]
        saved[pref] = get_property(pref);
    try {
        step("phase: bulkFK NEP");
        set_property("subscript","");
        set_property("choiceAdventure1322","2");
        set_property("choiceAdventure1324","5");
        string extraMax = ", -equip June cleaver, -equip Kramco Sausage-o-Matic, "
            + (get_property("_partyHard") == "true" ? "equip " : "-equip ") + "PARTY HARD T-shirt";
        int attempts = 0;
        while (to_int(get_property("_neverendingPartyFreeTurns")) < 10 && get_property("_questPartyFair") != "finished"){
            if (attempts++ >= 30)
                abort("NEP free-fight attempt limit reached.");
            mimicPrep(extraMax);
            int turns = total_turns_played();
            int fights = to_int(get_property("_neverendingPartyFreeTurns"));
            if ((!adv1($location[The Neverending Party])
                    && to_int(get_property("_neverendingPartyFreeTurns")) <= fights)
                || current_round() > 0 || handling_choice())
                abort("Unfinished NEP encounter.");
            if (total_turns_played() != turns)
                abort("A turn was spent in NEP; stopping.");
        }
    } finally {
        foreach pref, value in saved
            set_property(pref,value);
    }
}

void shadowRealmPP(){
    if (get_property("_mildEvilPerpetrated").to_int() < 3 && have_effect($effect[shadow affinity]) > 0){
        step("phase: PP Shadow Realm");
        while(get_property("_mildEvilPerpetrated").to_int() < 3){
            set_property("subscript","shadowRealmPP");
            if (get_property("questRufus") == "unstarted")
                use($item[closed-circuit pay phone]);
            mimicPrep();
            set_property("backOverride",", equip bat wings");
            set_property("acc3Override",", equip Flash Liquidizer Ultra Dousing Accessory");
            set_property("mainOverride",", equip monodent of the sea");
            retrieve_item($item[waffle]);
            int before = get_property("_mildEvilPerpetrated").to_int();
            adv1($location[Shadow Rift (The Misspelled Cemetary)]);
            if (get_property("_mildEvilPerpetrated").to_int() <= before)
                abort("shadowRealmPP: Mild Evil didn't land; stopping.");
        }
        clearOverrides();
        set_property("subscript","");
    }
}

void luckyD1(){
    if (have_effect($effect[One Coin In a Fountain]) == 0){
        if (familiar_weight($familiar[comma chameleon]) >= 7 || familiar_weight($familiar[grey goose]) >= 7){
            set_property("subscript","pinkslip");
            underwaterPrep();
            set_auto_attack(0);
            if (familiar_weight($familiar[grey goose]) >= 7)
                set_property("famOverride","grey goose");
            else
                altFam($familiar[grey goose]);
            retrieve_item($item[mer-kin pinkslip]);
            adv1($location[the dive bar]);
        }
        set_property("subscript","");
        roseFountain();
    }
    while (have_effect($effect[Lucky!]) > 0 && my_inebriety() <= inebriety_limit()){
        mimicprep();
        retrieve_item($item[shadow brick]);
        adv1($location[An Octopus's Garden]);
    }
    clearOverrides();
}

void weakMonsters(){
    step("phase: weakMonsters start");
    set_property("acc3Override",", equip " + timeBadge());
    set_property("subscript","weakling");
    retrieve_item($item[shard of double-ice]);
    if (have_effect($effect[coldform]) == 0)
        use($item[phial of coldness]);
    equip($slot[acc3],timeBadge());
    snowman();
    // fightPicker() returns one key per call, in strict priority order; run that
    // fight, then re-ask. It also sets offOverride and buffs ML as needed.
    // settleStance() before every fightPicker() so the pick is made with the real
    // combat gear on, not whatever the last dispatch left equipped.
    settleStance();
    boolean previousGingerbread;
    string pick = fightPicker();
    while (pick != "done"){
        set_property("subscript","weakling");

        if (pick == "gingerbread"){
            step("phase: weakMonsters gingerbread");
            gingerbread(previousGingerbread);
        } else if (pick == "pearloP1"){
            step("phase: weakMonsters pearl P1");
            pearloP1();
        } else if (pick == "leaflet"){
            step("phase: weakMonsters flaming leaflets");
            mimicPrep();
            main@preadventure( );
            if (get_property("_tiedUpFlamingLeafletFought") == "false"){
                use($item[tied-up flaming leaflet]);
            } else {
                visit_url("campground.php?preaction=leaves");
                visit_url("choice.php?"+my_hash()+"&whichchoice=1510&option=1&leaves=11");
                run_combat();
            }
            main@postadventure( );
        } else if (pick == "augustCat"){
            step("phase: weakMonsters August Cat Day (skeletal cat)");
            mimicPrep();
            augustCat();
        } else if (pick == "BRICKO"){
            step("phase: weakMonsters BRICKO ooze");
            mimicPrep();
            main@preadventure( );
            use($item[bricko ooze]);
            main@postadventure( );
        } else if (pick == "speakeasy"){
            set_property("FKRunEligible","true");
            step("phase: weakMonsters traveling hobo");
            mimicPrep(",-equip mobius");
            if (get_workshed( ) == $item[Hell's Bell Choir])
                hellsbellsDemon($location[An Unusually Quiet Barroom Brawl], $monster[traveling hobo], $monster[Attentive demon]);
            adv1($location[An Unusually Quiet Barroom Brawl]);
            cli_execute("/hellsbells 0000000");
            set_property("FKRunEligible","false");
        } else if (pick == "shorts"){
            step("phase: weakMonsters cargo shorts (haxx0r)");
            shorts();
        } else if (pick == "lynyrd"){
            step("phase: weakMonsters lynyrd snare");
            mimicPrep();
            main@preadventure( );
            use($item[lynyrd snare]);
            main@postadventure( );
        } else if (pick == "trickortreat"){
            step("phase: weakMonsters trick-or-treat kid");
            mimicPrep();
            set_property("hatOverride",", equip beholed bedsheet");
            main@preadventure( );
            candy("fight");
            main@postadventure( );
            set_property("hatOverride","");
        } else if (pick == "zeppelin"){
            step("phase: weakMonsters red zeppelin / archaeologist");
            if (to_int(get_property("_archSpadeDigs")) < 11) {
                set_property("archSkeleton","true");
                mimicPrep();
                archaeologist();
                set_property("archSkeleton","false");
            } else if (to_int(get_property("_glarkCableUses")) < 5 && can_adventure($location[A Mob of Zeppelin Protesters])){
                set_property("FKRunEligible","true");
                if (get_property("questL11Ron") == "step4") {
                    set_property("mainOverride",", equip legendary seal-clubbing club");
                    set_property("backOverride",", equip retrocape (heck kill)");
                } else {
                    set_property("mainOverride","");
                    set_property("backOverride","");
                }
                mimicPrep();
                retrieve_item(5,$item[glark cable]);
                adv1($location[the red zeppelin]);
                set_property("FKRunEligible","false");
            }
            set_property("mainOverride","");
        } else if (pick == "sandworm"){
            step("phase: weakMonsters giant sandworm (quad tom)");
            // Drum machine worms aren't free like quad tom ones, so each spends a loose
            // free kill. mimicPrep first: it would overwrite the gear looseFK() asks for.
            mimicPrep();
            if (numeric_modifier("item drop") > 3500 && get_property("_partialTombstonesUsed").to_int() < 5 && looseFK(true)){
                DMachine();
                set_property("subscript","weakling");
                set_property("shirtOverride","");
                set_property("acc1Override","");
            } else
                sandworm();
            // Out of quad toms -- stop other _aprilBandTomUses < 3 guards retrying.
            if (available_amount($item[Apriling band quad tom]) == 0)
                set_property("_aprilBandTomUses","3");
        } else if (pick == "vibrating demon"){
            step("phase: vibrating demon");
            if (get_workshed( ) == $item[Hell's Bell Choir])
                hellsbellsDemon($location[The Dive Bar], $monster[mer-kin tippler], $monster[Vibrating demon]);
            adv1($location[The Dive Bar]);
            cli_execute("/hellsbells 0000000");
        } else if (pick == "saber"){
            step("phase: weakMonsters Glacier of Jerks (saber)");
            finishSaber();
        } else if (pick == "ghost"){
            step("phase: weakMonsters paranormal ghost (walkie-talkie)");
            mimicPrep();
            location ghostLoc = walkieGhost();
            if (ghostLoc != $location[none])
                adv1(ghostLoc);
        }            
        settleStance();
        previousGingerbread = pick == "gingerbread";
        pick = fightPicker();
    }
    step("phase: special leaf monsters");
    cli_execute("buy 4 lit leaf lasso");
    if (get_property("_tiedUpFlamingMonsteraFought") == "false"){
        mimicPrep();
        main@preadventure( );
        use($item[tied-up flaming monstera]);
        main@postadventure( );
    }
    if (get_property("_tiedUpLeaviathanFought") == "false"){
        mimicPrep();
        main@preadventure( );
        use($item[tied-up leaviathan]);
        main@postadventure( );
    }

    set_property("acc3Override","");
    set_property("mainOverride","");
    set_property("offOverride","");
    set_property("hatOverride","");
    set_property("subscript","");
}

void LBMWPrep(boolean lantern){
    if (lantern == true){
        set_property("backOverride",", equip retrocape (heck kill)");
    }
    if (get_auto_attack() == 0)
        aa("facsimile");
    set_property("acc3Override",", equip " + timeBadge());
    retrieve_item($item[shard of double-ice]);
    mimicPrep();
}

// Loot every wine / bowl / incense first, then fight every listed monster, then
// leave. Fights get the usual mimic prep and pre/post-adventure hooks, which
// means re-entering the garden afterwards, because the maximize can't run
// from inside the choice. Loot that a monster was blocking unlocks once it dies.
void roseGarden(){
    if (get_property("_roseGardenDone") == "true")
        return;
    if (mall_price($item[black rose pentacle]) < mall_price($item[pocket wish]) && item_amount($item[black rose pentacle]) == 0)
        retrieve_item($item[black rose pentacle]);
    string garden = "campground.php?action=rosegarden";
    string page = visit_url(garden);
    int loopCount = 0;
    while (inRoseGarden(page)){
        if (loopCount++ > 40)
            abort("roseGarden: looped over 40 times -- an interaction probably isn't changing the garden");
        int loot = roseFind("Take", roseLoot);
        if (loot >= 0){
            page = roseInteract(loot);
            continue;
        }

        if (roseFind("Fight", roseMonsters) < 0) break;
        run_choice(2);   // step out so the maximizer can change gear
        mimicprep();
        main@preadventure();
        page = visit_url(garden);
        int mob = roseFind("Fight", roseMonsters);
        if (mob < 0) continue;
        roseInteract(mob);
        if (current_round() > 0)
            run_combat();
        run_choice(2);
        main@postadventure();
        page = visit_url(garden);
    }
    set_property("_roseGardenDone","true");
}

void locationBasedWeakMonsters(){
    step("phase: weakMonsters start");
    set_property("subscript","weakling");
    if (have_effect($effect[coldform]) == 0)
        use($item[phial of coldness]);
    equip($slot[acc3],timeBadge());
    if (dayType() == 0 && mall_price($item[Homeowner's loam]) < 40000){
        float loamsToUse = ceil((40000-mall_price($item[Homeowner's loam]))/1500);
        if (get_property("_loamsUsed").to_int() < loamsToUse){
            use(loamsToUse,$item[homeowner's loam]);
            set_property("_loamsUsed",get_property("_loamsUsed").to_int() + loamsToUse);
        }
    }
    neverendingParty();
    snowman();
    step("phase: weakMonsters gingerbread");
    while (to_int(get_property("_gingerbreadCityTurns")) < 30){
        LBMWPrep (false);
        gingerbread(false);
    }
    step("phase: weakMonsters pearl P1");
    if (looseFK(pearloP1Done())){
        while (looseFK(pearloP1Done())){
            LBMWPrep (false);
            pearloP1();
        }
        set_property("FKRunEligible","false");
        set_property("offOverride","");
        set_property("acc1Override","");
        set_property("acc2Override","");
    }
    set_property("subscript","weakling");
    if (get_property("_speakeasyFreeFights").to_int() < 3){
        set_property("FKRunEligible","true");
        while (to_int(get_property("_speakeasyFreeFights")) < 3){
            step("phase: weakMonsters traveling hobo");
            LBMWPrep (true);
            adv1($location[An Unusually Quiet Barroom Brawl]);
        }
        set_property("FKRunEligible","false");
    }
    if (get_property("questPAGhost") == "started" && get_property("ghostLocation") != ""){
        step("phase: weakMonsters paranormal ghost (walkie-talkie)");
        LBMWPrep (true);
        while (get_property("ghostLocation").to_location() != $location[none])
            adv1(get_property("ghostLocation").to_location());
    }
    while (to_int(get_property("_glarkCableUses")) < 5 && can_adventure($location[A Mob of Zeppelin Protesters])){
        if (get_property("_glarkCableUses").to_int() <= 3)
            set_property("FKRunEligible","true");
        if (get_property("questL11Ron") == "step4")
            set_property("mainOverride",", equip legendary seal-clubbing club");
        else
            set_property("mainOverride","");
        LBMWPrep (true);
        if (to_int(get_property("_glarkCableUses")) == 4 && get_property("shrunkenHeadZombieMonster") == ""){
            set_property("mainOverride",", equip angelbone totem");
            equip($slot[off-hand],$item[angelbone totem]);
            equip($slot[off-hand],$item[shrunken head]);
            set_property("offOverride",", 1000 bonus shrunken head");
            equip($slot[weapon],$item[angelbone totem]);
        }
        retrieve_item(5,$item[glark cable]);
        adv1($location[the red zeppelin]);
        set_property("mainOverride","");
        set_property("offOverride","");
        set_property("backOverride","");
        if (get_property("_glarkCableUses").to_int() > 3)
            set_property("FKRunEligible","false");
    }
}

void nonlocationBasedWeakMonsters(){
    step("phase: weakMonsters red zeppelin / archaeologist");
    while (to_int(get_property("_archSpadeDigs")) < 11){
        set_property("archSkeleton","true");
        LBMWPrep (true);
        archaeologist();
        set_property("archSkeleton","false");
    }
    if (get_property("_aug8Cast") == "false" && to_int(get_property("_augSkillsCast")) < 4){
        step("phase: weakMonsters August Cat Day (skeletal cat)");
        LBMWPrep (true);
        augustCat();
    }
    if (to_int(get_property("_brickoFights")) < 10){
        step("phase: weakMonsters BRICKO ooze");
        LBMWPrep (true);
        main@preadventure( );
        use($item[bricko ooze]);
        main@postadventure( );
    }
    if (get_property("_cargoPocketEmptied") != "true"){
        step("phase: weakMonsters cargo shorts (haxx0r)");
        buffML($monster[1335 HaXx0r]);
        shorts();
    }
    step("phase: weakMonsters lynyrd snare");
    while (to_int(get_property("_lynyrdSnareUses")) < 3){
        LBMWPrep (true);
        main@preadventure( );
        use($item[lynyrd snare]);
        main@postadventure( );
    }
    while (contains_text(get_property("_trickOrTreatBlock"), "D")){
        step("phase: weakMonsters trick-or-treat kid");
        LBMWPrep (true);
        set_property("hatOverride",", equip beholed bedsheet");
        main@preadventure( );
        buffML($monster[vandal kid]);
        candy("fight");
        main@postadventure( );
        set_property("hatOverride","");
    }
    while (to_int(get_property("_aprilBandTomUses")) < 3
        && available_amount($item[Apriling band quad tom]) > 0){
        step("phase: weakMonsters giant sandworm (quad tom)");
        sandworm();
    }
    if (my_fullness() < fullness_limit() && my_class() != $class[seal clubber]){
        equip($item[devilbone corset]);
        equip($slot[acc3],$item[angelbone chopsticks]);
        eat($item[eldritch mushroom pizza]);
        cli_execute("unequip devilbone corset; unequip angelbone chopsticks");
    }
    while (to_int(get_property("_leafMonstersFought")) < 5
            || get_property("_tiedUpFlamingLeafletFought") == "false"){
        step("phase: weakMonsters flaming leaflets");
        LBMWPrep (true);
        main@preadventure( );
        buffML($monster[flaming leaflet]);
        if (get_property("_tiedUpFlamingLeafletFought") == "false"){
            use($item[tied-up flaming leaflet]);
        } else {
            visit_url("campground.php?preaction=leaves");
            visit_url("choice.php?"+my_hash()+"&whichchoice=1510&option=1&leaves=11");
            run_combat();
        }
        main@postadventure( );
    }
    step("phase: special leaf monsters");
    cli_execute("buy 4 lit leaf lasso");
    if (get_property("_tiedUpFlamingMonsteraFought") == "false"){
        mimicPrep();
        main@preadventure( );
        use($item[tied-up flaming monstera]);
        main@postadventure( );
    }
    if (get_property("_tiedUpLeaviathanFought") == "false"){
        mimicPrep();
        main@preadventure( );
        use($item[tied-up leaviathan]);
        main@postadventure( );
    }

    set_property("acc3Override","");
    set_property("mainOverride","");
    set_property("offOverride","");
    set_property("hatOverride","");
    set_property("subscript","");
}

// True while weakMonsters() still has something to do -- gates the call in
// bulkFK(). Mirrors fightPicker()'s availability checks (minus the HP math).
boolean weakMonstersLeft(){
    if (get_property("snojoAvailable") == "true" && to_int(get_property("_snojoFreeFights")) < 10) return true;
    if (to_int(get_property("_gingerbreadCityTurns")) < 30) return true;
    if (to_int(get_property("_leafMonstersFought")) < 5) return true;
    if (get_property("_tiedUpFlamingLeafletFought") == "false") return true;
    if (to_int(get_property("_brickoFights")) < 10) return true;
    if (to_int(get_property("_speakeasyFreeFights")) < 3) return true;
    if (get_property("_cargoPocketEmptied") != "true") return true;
    if (to_int(get_property("_lynyrdSnareUses")) < 3) return true;
    if (contains_text(get_property("_trickOrTreatBlock"), "D")) return true;
    if ((to_int(get_property("_glarkCableUses")) < 5 || to_int(get_property("_archSpadeDigs")) < 11)
        && can_adventure($location[A Mob of Zeppelin Protesters])) return true;
    if (to_int(get_property("_aprilBandTomUses")) < 3
        && available_amount($item[Apriling band quad tom]) > 0) return true;
    if (dayType() == 1 && get_property("_saberForceUses").to_int() < 5
        && available_amount($item[Fourth of May Cosplay Saber]) > 0) return true;
    if (get_property("_tiedUpFlamingMonsteraFought") == "false"
        && mall_price($item[tied-up flaming monstera]) < 15000) return true;
    if (get_property("_tiedUpLeaviathanFought") == "false"
        && mall_price($item[tied-up leaviathan ]) < 15000) return true;
    if (get_property("_aug8Cast") == "false"
        && to_int(get_property("_augSkillsCast")) < 4) return true;
    if (get_property("questPAGhost") == "started"
        || (get_property("questPAGhost") == "unstarted"
            && total_turns_played() >= to_int(get_property("nextParanormalActivity"))
            && item_amount($item[almost-dead walkie-talkie]) > 0)) return true;
    return false;
}

boolean EmbezBetter(){
    int n = mall_price($item[11-leaf clover])/700;
    if (n < (numeric_modifier($modifier[meat drop])/100 + 1))
        return true;
    return false;
}

void embezzler(){
    while ((get_property("_aprilBandSaxophoneUses").to_int() < 3 || EmbezBetter()) && dayType() == 1){
        altFam($familiar[robortender]);
        if (!contains_text(get_property("_roboDrinks"), "drive-by shooting")){
            retrieve_item($item[drive-by shooting]);
            visit_url("inventory.php?action=robooze&which=1&whichitem=9396");
        }
        set_property("script","embezzler");
        set_property("unconditionalOverride","meat drop, equip mafia pointer finger");
        if (get_property("_batWingsFreeFights").to_int() < 5)
            set_property("unconditionalOverride",get_property("unconditionalOverride") +", equip bat wings");
        if (get_property("clubEmNextWeekMonster") != "" && total_turns_played() >= get_property("clubEmNextWeekMonsterTurn").to_int() + 8){
            set_property("unconditionalOverride",get_property("unconditionalOverride") +", equip legendary seal club");
            if (have_familiar($familiar[Reanimated Reanimator]))
                set_property("famOverride","Reanimated Reanimator");
        }
        if (have_effect($effect[Lucky!]) == 0){
            getLucky();
        }
        adv1($location[Cobb's knob treasury]);
    }
}

// ─── familiar XP budget ──────────────────────────────────────────────────────
int mimicXpNeeded(){
    if (!have_familiar($familiar[chest mimic]))
        return 0;
    int eggsLeft = max(0, 11 - to_int(get_property("_mimicEggsObtained")));
    return (eggsLeft * 50 - $familiar[chest mimic].experience);
}

// XP the cooler yeti still needs: 400 for today's boon, or 0 once it's claimed.
int yetiXpNeeded(){
    if (!have_familiar($familiar[cooler yeti]) || get_property("_coolerYetiAdventures").to_boolean())
        return (0 - $familiar[cooler yeti].experience);
    return (400 - $familiar[cooler yeti].experience);
}

familiar famXpTarget(){
    int mimic = mimicXpNeeded();
    int yeti = yetiXpNeeded();
    boolean eggsLayable = to_int(get_property("_backUpUses")) < 11;
    familiar fam = $familiar[unspeakachu];
    // Day 1: the goose takes XP first until it reaches 49 experience (weight 7).
    if (dayType() == 0 && have_familiar($familiar[grey goose]) && $familiar[grey goose].experience < 49)
        fam = $familiar[grey goose];
    else if (mimic > 0 && (eggsLayable || yeti <= 0))
        fam = $familiar[chest mimic];
    else if (yeti > 0)
        fam = $familiar[cooler yeti];
    if (dayType() == 0 && fam == $familiar[unspeakachu]){
        if (mimic > -550)
            fam = $familiar[chest mimic];
        else if (yeti > -400)
            fam = $familiar[cooler yeti];
    }
    print("fam XP: mimic needs " + mimic + ", yeti needs " + yeti + " -> " + fam, "blue");
    return fam;
}

// The day's 3 God Lobster fights (via dish of clarified butter). Each goes to
// whichever familiar still needs XP; once both targets are met the fights run
// in whatever stance the caller left, as before.
void godLobster(){
    if (get_property("_godLobsterFights").to_int() >= 3)
        return;
    string[string] saved;
    foreach pref in $strings[unconditionalOverride,maxOverride,famOverride,hatOverride,mainOverride,weaponOverride,offOverride,backOverride,shirtOverride,pantsOverride,acc1Override,acc2Override,acc3Override,famEquipOverride,bonusOverride,tuneMLOverrides,subscript,FKRunEligible]
        saved[pref] = get_property(pref);
    int autoattack = get_auto_attack();
    familiar caller = my_familiar();
    try {
        clearOverrides();
        set_property("subscript","godLobster");
        set_property("FKRunEligible","false");
        set_auto_attack(0);
        if (get_property("_godLobsterFights").to_int() < 3){
            familiar fam = famXpTarget();
            if (fam == $familiar[none]) fam = $familiar[stocking mimic];
            set_property("famOverride",fam.to_string());
            set_property("maxOverride",fam == $familiar[stocking mimic] ? "familiar weight" : "familiar experience");
            main@preadventure();
            int fights = get_property("_godLobsterFights").to_int();
            use($item[dish of clarified butter]);
            if (current_round() > 0 || handling_choice() || in_multi_fight()
                || get_property("_godLobsterFights").to_int() <= fights
                || get_property("_lastCombatWon") != "true")
                abort("God Lobster dish did not finish with a win; stopping.");
        }
    } finally {
        foreach pref, value in saved
            set_property(pref,value);
        set_auto_attack(autoattack);
        if (current_round() == 0 && !handling_choice() && !in_multi_fight() && my_familiar() != caller)
            use_familiar(caller);
    }
}

// Everything a Hidden City step can change. The fights are free, so turn count
// can't be used as the progress signal -- compare this before/after instead.
string hiddenCityState(){
    return get_property("_drunkPygmyBanishes") + "|" + get_property("zigguratLianas") + "|"
        + get_property("banishedMonsters") + "|" + get_property("_candyCaneSwordOvergrownShrine") + "|"
        + have_effect($effect[Everything looks Beige]) + "|" + my_adventures();
}

// One Hidden City step: pygmy banish, then shrine parachute, then lianas.
// Returns false when there was nothing to do or the step changed nothing, so
// callers can loop on it without hanging.
boolean restOfHiddenCity(){
    if (!can_adventure($location[An Overgrown Shrine (Southeast)]) || (get_property("zigguratLianas") > 0 && to_int(get_property("_drunkPygmyBanishes")) >= 11))
        return false;
    string before = hiddenCityState();
    set_property("maxOverride","familiar experience");
    if (to_int(get_property("_drunkPygmyBanishes")) < 11){
        set_property("famOverride",famXpTarget().to_string().to_lower_case());
        drunkPygmy();
    } else if (have_effect($effect[Everything looks Beige]) == 0 && have_item($item[crepe paper parachute cape])){
        set_property("famOverride",famXpTarget().to_string().to_lower_case());
        adv1($location[An Overgrown Shrine (Southeast)]);
        cli_execute("equip weapon antique machete");
        visit_url("inventory.php?action=parachute");
        visit_url("choice.php?option=1&whichchoice=1543&monid=1426");
    } else if (get_property("zigguratLianas") == 0 && (($familiar[cooler yeti].experience < 360 && get_property("coolerYetiMode") == "") || dayType() == 1)){
        set_property("famOverride",famXpTarget().to_string().to_lower_case());
        lianas();
    } else {
        return false;
    }
    aa("facsimile");
    if (hiddenCityState() == before){
        print("restOfHiddenCity: step made no progress, stopping", "red");
        return false;
    }
    return true;
}

// The Witchess piece (bishop / rook / knight) whose drop is worth the most in the
// mall right now, among those in the locket. Each drops one item at 100%, so the
// value is just the mall price. Defaults to the bishop.
monster bestWitchessPiece(){
    monster best = $monster[Witchess Bishop];
    int bestValue = -1;
    foreach mon in $monsters[Witchess Bishop, Witchess Rook, Witchess Knight]{
        if (!haveLocketMonster[mon])
            continue;
        int value;
        foreach idx, rec in item_drops_array(mon)
            value += max(0, mall_price(rec.drop)) * rec.rate / 100;
        print(mon + " drop worth " + value, "blue");
        if (value > bestValue){
            best = mon;
            bestValue = value;
        }
    }
    return best;
}

void miscellaneousFams(){
    step("phase: miscellaneous fams");
    if (get_property("_machineTunnelsAdv").to_int() < 5 && mall_price($item[self-dribbling basketball]) + mall_price($item[Deep Machine Tunnels snowglobe]) <= 10000){
        if (have_effect($effect[Inside The Snowglobe]) == 0)
            use($item[Deep Machine Tunnels snowglobe]);
        while (get_property("_machineTunnelsAdv").to_int() < 5){
            altFam($familiar[machine elf]);
            set_property("subscript","NonSMFK");
            set_property("maxOverride","item drop");
            if (get_workshed( ) == $item[Hell's Bell Choir])
                hellsbellsDemon($location[The Deep Machine Tunnels], $monster[Perceiver of Sensations], $monster[Attentive demon]);
            adv1($location[The Deep Machine Tunnels]);
            cli_execute("/hellsbells 0000000");
        }
        set_property("subscript","");
        set_property("maxOverride","familiar weight");
    }
    if (get_property("_pocketProfessorLectures").to_int() == 0 && get_property("_locketMonstersFought").split_string(",").count() < 2){
        string profTarget;
        profTarget = bestWitchessPiece().to_string();
        set_property("maxOverride","familiar weight");
        if (get_property("clubEmNextWeekMonster") == "")
            set_property("mainOverride",", equip legendary seal clubbing club");
        set_property("offOverride", ", 1000 bonus kol con snowglobe");
        set_property("acc1Override", ", equip Mr. Cheeng's spectacles");
        set_property("acc2Override", ", equip Lucky gold ring");
        set_property("acc3Override", ", equip Portable Laughing Stock");
        set_property("subscript","NonSMFK");
        altFam($familiar[Pocket Professor]);
        main@preadventure();
        cli_execute("reminisce " + profTarget);
        while (get_property("_chainedRelativityMonster").to_monster() == profTarget.to_monster())
            run_combat();
        set_property("pantsOverride","");
        set_property("offOverride", "");
        set_property("acc1Override", "");
        set_property("acc2Override", "");
        set_property("acc3Override", "");
        set_property("offOverride", "");
        set_property("subscript","");
    }
    if (available_amount($item[greatest american pants]) == 0 && to_int(get_property("_navelRunaways")) < 3)
        stashgrab($item[greatest american pants]);
    while (to_int(get_property("_navelRunaways")) < 3 && available_amount($item[greatest american pants]) > 0){
        set_property("famOverride","peace turkey");
        set_property("maxOverride","combat rate, -equip drunkula's wineglass");
        set_property("offOverride",", 1000 bonus rake");
        set_property("mainOverride",", equip june cleaver");
        set_property("pantsOverride",", equip greatest american pants");
        set_property("acc1Override",", equip spring shoes");
        adv1($location[Cobb's Knob Treasury]);
    }
    if (available_amount($item[greatest american pants]) > 0){
        stashreturn($item[greatest american pants]);
        clearOverrides();
    }
    if (get_property("_banderRunaways").to_int() < 30){
        if (have_effect($effect[Apriling Band Battle Cadence]) == 0 && total_turns_played() >= get_property("nextAprilBandTurn").to_int())
            cli_execute("aprilband effect c");
        while (get_property("_banderRunaways").to_int() < (my_familiar().familiar_weight() + weight_adjustment() - (my_familiar() == $familiar[comma chameleon] ? 5 : 0)) / 5){
            set_auto_attack(0);
            if (nextTrainStation() == "meat_mine" && get_property("_godLobsterFights").to_int() < 3){
                godLobster();
                continue;
            } else if (nextTrainStation() == "meat_mine" && (get_property("zigguratLianas") == 0 || to_int(get_property("_drunkPygmyBanishes")) < 11)
                && restOfHiddenCity()){
                continue;
            }
            set_auto_attack(0);
            if ($location[Cobb's Knob Treasury].combat_percent < 100)
                cli_execute("gain 15 combat");
            set_property("subscript","stompingBoots");
            set_property("maxOverride","familiar weight");
            if (get_property("_banderRunaways").to_int() < ((my_familiar().familiar_weight() + weight_adjustment( ))/5 - 10)){
                set_property("offOverride",", 1000 bonus rake");
                set_property("mainOverride",", equip june cleaver");
                set_property("acc1Override",", equip spring shoes");
            } else {
                set_property("offOverride","");
                set_property("mainOverride","");
                set_property("acc1Override","");
            }
            altFam($familiar[Pair of Stomping Boots]);
            if (get_property("_pantsgivingCount").to_int() < 50 || (get_property("_pantsgivingCount").to_int() > 450 && get_property("_pantsgivingCount").to_int() < 501) || (pantsgivingAvailable() > get_property("_pantsgivingFullness").to_int() && dayType() == 0)){
                if (available_amount($item[pantsgiving]) == 0)
                    stashgrab($item[pantsgiving]);
                if (available_amount($item[pantsgiving]) > 0)
                    set_property("pantsOverride",", equip pantsgiving");
            } else if (get_property("sweat").to_int() < 90)
                set_property("pantsOverride",", equip designer sweatpants");
            else
                set_property("pantsOverride","");
            adv1($location[Cobb's Knob Treasury]);
        }
        set_property("subscript","");
        if (get_auto_attack() == 0)
            aa("facsimile");
        set_property("pantsOverride","");
        set_property("offOverride","");
        set_property("mainOverride","");
        set_property("acc1Override","");
        stashreturn($item[pantsgiving]);
    }
}

// Combat zones you can adventure in now that the peridot hasn't been used in today.
boolean [location] unperiledLocations(){
    boolean [location] unperiled;
    boolean [location] periled = periledLocations();
    foreach loc in $locations[]{
        if (periled[loc] || loc.combat_percent <= 0 || count(get_monsters(loc)) == 0)
            continue;
        if (can_adventure(loc))
            unperiled[loc] = true;
    }
    return unperiled;
}

// gCLI: call StockingMimic.ash perilUnused  - prints those zones grouped by zone.
void perilUnused(){
    boolean [string][location] byZone;
    int total = 0;
    foreach loc in unperiledLocations(){
        byZone[loc.zone][loc] = true;
        total++;
    }
    foreach zone in byZone{
        print(zone, "blue");
        foreach loc in byZone[zone]
            print("    " + loc + " (" + loc.to_int() + ")" + (loc.wanderers ? "" : " - no wanderers"));
    }
    print(total + " adventurable zones not in _perilLocations.", "green");
}

void peridotFishing(){
    if (get_property("_doneFishing") == "true")
        return;
    string perilLocations;
    whitelist("Temporary");
    	codpiece("heartstone,blood cubic zirconia,baseball diamond,peridot of peril,tuesday's ruby");
    repeat {
        perilLocations = get_property("_perilLocations");
        foreach loc in $locations[The Spooky Forest,The Unquiet Garves,The Bat Hole Entrance,
              Guano Junction,The Batrat and Ratbat Burrow,
              The Beanbat Chamber,Outskirts of Camp Logging Camp,Camp Logging Camp,
              South of the Border,Cobb's Knob Laboratory,
              The Penultimate Fantasy Airship,The Sleazy Back Alley,
              The Haunted Pantry,The Outskirts of Cobb's Knob,
              The Haiku Dungeon,The Briny Deeps,The Brinier Deepers,The Briniest Deepests,
              An Octopus's Garden,The Wreck of the Edgar Fitzsimmons,
              Madness Reef,The Marinara Trench,
              Anemone Mine,The Dive Bar,The Mer-Kin Outpost,The Coral Corral,Mer-kin Elementary School,
              Mer-kin Library,The Red Queen's Garden,
              The Enormous Greater-Than Sign,Noob Cave,
              The Laugh Floor,Infernal Rackets Backstage,
              Cobb's Knob Barracks,Cobb's Knob Kitchens,
              Cobb's Knob Harem,Cobb's Knob Treasury,
              The Defiled Cranny,The Defiled Niche,
              The Defiled Nook,The Goatlet,
              The Hidden Temple,The Smut Orc Logging Camp,
              The Caliginous Abyss,Dreadsylvanian Woods,
              Dreadsylvanian Village,Dreadsylvanian Castle,
              The Hidden Bowling Alley,The Hidden Park,
              The Degrassi Knoll Restroom,The Degrassi Knoll Bakery,
              The Degrassi Knoll Gym,The Degrassi Knoll Garage,
              The Old Landfill,The Arid\, Extra-Dry Desert,
              The Red Zeppelin,The Thinknerd Warehouse,
              The Haunted Kitchen,The Haunted Conservatory,
              The Black Forest,The Skeleton Store,
              Madness Bakery,The Overgrown Lot,The Deep Machine Tunnels,
              An Unusually Quiet Barroom Brawl,The Fungus Plains,
              Hero's Field,Vanya's Castle,Megalo-City,Pandamonium Slums,A Mob of Zeppelin Protesters]{
            set_property("subscript","peridot");
            if (periledLocations()[loc] == false && can_adventure(loc) == true && loc.wanderers == true){
                print (turns_until_forced_noncombat(loc) + " at " + loc);
                if (loc == $location[Guano Junction] && dayType() == 1)
                    continue;
                if (loc == $location[the black forest] && ($location[the black forest].last_noncombat_turns_spent >= 9 || $location[the black forest].last_noncombat_turns_spent == 5))
                    continue;
                else if (loc == $location[the black forest]){
                    print ("DEBUG: " + $location[the black forest].last_noncombat_turns_spent, "red");
                }
                if (loc == $location[Pandamonium Slums] && available_amount($item[Hey Deze map]) == 0)
                    continue;
                if (loc == $location[The Deep Machine Tunnels] && have_effect($effect[Inside The Snowglobe]) == 0)
                    continue;
                if (loc == $location[The Degrassi Knoll Garage] && get_property("questM01Untinker") == "started")
                    continue;
                if (turns_until_forced_noncombat(loc) == 0) 
                    continue;
                mimicPrep();
                set_property("offOverride",", 1000 bonus Kramco Sausage-o-Matic");
                set_property("acc2Override",", equip eternity codpiece");
                set_property("acc3Override",", bonus mafia pointer");
                if (loc == $location[The Unquiet Garves]){
                    put_closet(item_amount($item[grave robbing shovel]),$item[grave robbing shovel]);
                    put_closet(item_amount($item[rusty grave robbing shovel]),$item[rusty grave robbing shovel]);
                }
                if (get_property("_timeCopsFoughtToday").to_int() < 10)
                    set_property("acc1Override",", equip mobius");
                if (loc.zone == "The Mer-Kin Deepcity"){
                    set_property("hatOverride",", equip mer-kin scholar mask");
                    set_property("pantsOverride",", equip Mer-kin scholar tailpiece");
                    cli_execute("closet put * mer-kin hallpass");
                }else if (loc.environment == "underwater"){
                    set_property("backOverride",", equip Elf Guard SCUBA tank");
                    if (loc == $location[the caliginous abyss])
                        set_property("acc1Override",", equip black glass");
                }else if (loc.zone == "The 8-Bit Realm") {
                    set_property("acc3Override",", equip continuum");
                }

                adv1(loc);
                set_property("hatOverride","");
                set_property("pantsOverride","");
                set_property("backOverride","");
            }
            set_property("offOverride","");
            set_property("acc2Override","");
            set_property("acc3Override","");
        }
    } until (perilLocations == get_property("_perilLocations"));
    whitelist("homeclan");
    codpiece("heartstone,blood cubic zirconia,baseball diamond,tuesday's ruby,tuesday's ruby");
    set_property("acc1Override","");
    set_property("offOverride","");
    set_property("subscript","");
    set_property("_doneFishing","true");
}

void eldritchFights(){
    if (evokeReady()){
        main@preadventure();
        if (have_effect($effect[Crappily Disguised as a Waiter]) == 0
            && (item_amount($item[crappy waiter disguise]) > 0 || buy(1, $item[crappy waiter disguise], 10000) == 1))
            use($item[crappy waiter disguise]);
        if (have_effect($effect[Crappily Disguised as a Waiter]) > 0){
            int autoattack = get_auto_attack();
            try {
                set_auto_attack(0);
                if (!use_skill(1, $skill[Evoke Eldritch Horror]))
                    abort("Evoke Eldritch Horror failed to cast.");
                run_combat();
                if (!get_property("_eldritchHorrorEvoked").to_boolean() || current_round() > 0)
                    abort("Evoke Eldritch Horror did not finish.");
            } finally {
                set_auto_attack(autoattack);
            }
            main@postadventure();
        } else
            print("Skipping Evoke Eldritch Horror: waiter disguise unavailable within 10,000 Meat.", "blue");
    }
    if (get_property("_eldritchTentaclesFoughtToday").to_int() < 11 && get_property("_eldritchTentacleFought") == "false"){
        main@preadventure();
        visit_url("place.php?whichplace=forestvillage&action=fv_scientist");
        if (have_skill($skill[Evoke Eldritch Horror]))
            run_choice(2);
        else
            run_choice(1);
        main@postadventure();
    }
}

void shadowRealmBuffUp(){
    //spell crit, spell damage, and mys
    foreach ef in $effects[Wizard Squint,OMG WTF,Sauce Monocle,Sweet Pirate Curse,Up To 11,Carol of the Hells,Gamer Rage,Imported Strength,Ultraheart,Visions of the Deep Dark Deeps,song of sauce]{
        if (ef == $effect[Gamer Rage] && available_amount($item[Jackass Plumber home game]) == 0)
            continue;
        if (have_effect(ef) > 0)
            continue;
        if (ef == $effect[Visions of the Deep Dark Deeps])
            cli_execute("maximize spooky res");
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        cli_execute(ef.default);
    }
}

void bulkFKD2(){
    step("phase: bulkFK start");
    set_property("inSpendAdv","true");
    set_property("script","FreeKill");
    if (get_auto_attack() == 0)
        aa("facsimile");
    if (get_campground() contains $item[Source Terminal])
        cli_execute("terminal educate digitize.edu; terminal educate extract.edu");
    momBuff();
    if (get_campground() contains $item[Witchess Set] && !get_property("_witchessBuff").to_boolean())
        cli_execute("witchess buff");
    campawayBuffs();
    if (get_property("baseballTeam") != "" && get_property("_baseballInnings").to_int() == 0)
        earlyBaseball();
    if (weakMonstersLeft())
        weakMonsters();
    step("phase: August Golem");
    augustGolem();
    set_property("subscript","");
    miscellaneousFams();
    step ("phase: use up hidden city");
    while (get_property("zigguratLianas") == 0 || to_int(get_property("_drunkPygmyBanishes")) < 11){
        if (!restOfHiddenCity())
            break;
    }
    if (get_property("CONSUME.BASEMEAT").to_int() < 250){
        if (my_spleen_use() < spleen_limit()){
            int toChew = floor((spleen_limit()-my_spleen_use())/2);
            chew (toChew,$item[Extrovermectin&trade;]);
            int mojo = 3-get_property("currentMojoFilters").to_int();
            use(mojo,$item[mojo filter]);
            if (get_property("coolerYetiMode") == "adventures" && mall_price($item[jar of fermented pickle juice]) < (251000 + mall_price($item[Hodgman's blanket]))){
                cli_execute("uneffect ur-kel");
                castATSong($skill[The Ode to Booze]);
                drink($item[jar of fermented pickle juice]);
                cli_execute("uneffect ode");
                castATSong($skill[Ur-Kel's Aria of Annoyance]);
            }
            toChew = floor((spleen_limit()-my_spleen_use())/2);
            chew (toChew,$item[Extrovermectin&trade;]);
        }
    }
    if (dayType() == 1 && get_property("_backUpUses").to_int() < 11 && !contains_text(get_property("banishedPhyla"),"fish"))
        banishFish();
    neverendingParty();
    if (have_effect($effect[coldform]) > 0){
        cli_execute("uneffect coldform");
        if (my_buffedstat($stat[muscle]) < 4500){
            cli_execute("gain 4500 muscle 100 maxmeatspent");
        }
    }
    step("phase: bulkFK habitat recall");
    habitatRecall();
    step("phase: bulkFK backup camera");
    backup();
    step("phase: bulkFK cyberzone");
    if (get_property("_cyberFreeFights").to_int() < 10){
        while (get_property("_cyberFreeFights").to_int() < 10){
            constructBanish();
            mimicPrep();
            cyberzone();
        }
    }
    step ("phase: rose garden");
    roseGarden();
    step("phase: bulkFK shadow rift");
    shadowRealmBuffUp();
    if (looseFK()){
        set_property("FKRunEligible","true");
        clearOverrides();
        while (have_effect($effect[shadow affinity]) > 0){
            if ($monster[shadow slab].elemental_resistance > 85 && my_buffedstat($stat[mysticality]) < 5000){
                if (have_item($item[Congressional Medal of Insanity]))
                    set_property("acc3Override",",equip congressional medal of");
            }
            shadowRealmFK();
        }
        set_property("FKRunEligible","false");
    }
    step("phase: bulkFK NC force");
    int bossPhaseStarted = now_to_int();
    try {
        shadowBossNCForce();
        while (get_property("noncombatForcerActive") == true || get_property("encountersUntilSRChoice").to_int() == 0){
            if (my_buffedstat($stat[mysticality]) < 5000)
                set_property("acc1Override",", equip congressional medal of insanity");
            shadowRealmFK(true);
            shadowBossNCForce();
        }
    } finally {
        fartoTiming("shadow_boss_phase", bossPhaseStarted);
    }
    step("phase: bulkFK loose FK");
    if (looseFK(false, true)){
        set_property("FKRunEligible","true");
        while (looseFK(false, true)){
            set_property("subscript","looseFK");
            if (baseballPlayers() >= 9 && get_property("_curveballFightsLeft").to_int() == 0 && get_property("_baseballInnings").to_int() < 3)
                baseballD();
            shadowRealmFK();
        }
        if (get_property("encountersUntilSRChoice").to_int() == 0)
            shadowRealmFK();
        set_property("FKRunEligible","false");
        set_property("subscript","");
    }
    step("phase: bulkFK reminisce");
    reminisce();
    step("phase: bulkFK glitch monster");
    if (get_property("_glitchMonsterFights") == 0 && have_item($item[\[glitch season reward name\]])){
        mimicPrep();
        main@preadventure( );
        eat($item[[glitch season reward name]]);
    }
    set_property("hatOverride","");
    step("phase: bulkFK god lobster");
    while (get_property("_godLobsterFights").to_int() < 3)
        godLobster();
    if (get_property("_molehillMountainUsed") == false){
        mimicPrep();
        main@preadventure( );
        use($item[molehill mountain]);
    }
    step("phase: bulkFK mimic egg");
    mimicEgg();
    step("phase: bulkFK faxing");
    faxing();
    if (item_amount($item[shaking 4-D camera]) > 0){
        mimicPrep();
        main@preadventure( );
        use($item[shaking 4-D camera]);
    }
    if (item_amount($item[envyfish egg]) > 0){
        mimicPrep();
        main@preadventure( );
        use($item[envyfish egg]);
    }
    if (my_class() == $class[seal clubber]){
        step("phase: bulkFK seals");
        seals();
    }
    eldritchFights();
    if (have_effect($effect[Lucky!]) > 0){
        if (have_familiar($familiar[robortender])){
            use_familiar($familiar[Robortender]);
            set_property("famOverride","robortender");
            if (!contains_text(get_property("_roboDrinks"), "drive-by shooting")){
                retrieve_item($item[drive-by shooting]);
                visit_url("inventory.php?action=robooze&which=1&whichitem=9396");
            }
        } else
            set_property("famOverride","jill-of-all-trades");
        set_property("script","embezzler");
        set_property("unconditionalOverride","meat drop, equip mafia pointer finger");
        if (get_property("_batWingsFreeFights").to_int() < 5)
            set_property("unconditionalOverride",get_property("unconditionalOverride") +", equip bat wings");
        adv1($location[Cobb's knob treasury]);
        set_property("script","FreeKill");
        set_property("unconditionalOverride","");
        set_property("famOverride","");
    }
    step("phase: peridot fishing");
    peridotFishing();
    ptrackOnce("postFKD2");
    codpiece("none");
    embezzler();
}
void locationBasedAdventuring(){
    miscellaneousFams();
    step ("phase: use up hidden city");
    while ((have_effect($effect[Everything looks Beige]) == 0 || $familiar[Cooler Yeti].experience < 400) && (get_property("zigguratLianas") == 0 || to_int(get_property("_drunkPygmyBanishes")) < 11)){
        if (!restOfHiddenCity())
            break;
    }
    step("phase: bulkFK habitat recall");
    habitatRecall();
    step("phase: bulkFK backup camera");
    backup();
    step("phase: bulkFK cyberzone");
    if (get_property("_cyberFreeFights").to_int() < 10){
        while (get_property("_cyberFreeFights").to_int() < 10){
            mimicPrep();
            cyberzone();
        }
    }
    shadowRealmPP();
    luckyD1();
    step ("phase: rose garden");
    roseGarden();
    if (my_spleen_use() < 15){
        step("phase: peridot fishing");
        peridotFishing();
    }
    if (item_amount($item[envyfish egg]) > 0 && get_property("_envyfishEggUsed") == "false"){
        set_property("subscript","");
        mimicPrep();
        main@preadventure( );
        use($item[envyfish egg]);
    }
    locationBasedWeakMonsters();
}
void dinnerLiverSpleen(){
    use_familiar($familiar[stooper]);
    equip($item[devilbone greaves]);
    equip($slot[acc1],$item[angelbone dice]);
    equip($slot[acc2],$item[devilbone rosary]);
    if (my_inebriety() <= inebriety_limit()){
        if (my_inebriety() == inebriety_limit()-3 && !drinkCupOf13s())
            drinksilent($item[friendly turkey]);
        if (my_inebriety() == inebriety_limit()-2)
            drinksilent($item[jack-o-lantern beer]);
        if (my_inebriety() == inebriety_limit())
            drinksilent($item[vintage smart drink]);
    }
    if (my_spleen_use() < spleen_limit()){
        if (get_property("CONSUME.BASEMEAT").to_int() >= 250){
            cli_execute("synthesize " + (spleen_limit()-my_spleen_use()) +" greed");
        } else {
            int toChew = floor((spleen_limit()-my_spleen_use())/2);
            chew (toChew,$item[Extrovermectin&trade;]);
            int mojo = 3-get_property("currentMojoFilters").to_int();
            use(mojo,$item[mojo filter]);
            toChew = floor((spleen_limit()-my_spleen_use())/2);
            chew (toChew,$item[Extrovermectin&trade;]);
        }
    }
}

void bulkFKD1(){
    set_property("inSpendAdv","true");
    set_property("script","FreeKill");
    equip($slot[acc3],timeBadge());
    buffML($monster[Flaming leaflet]);
    locationBasedAdventuring();
    if (my_spleen_use() < 10){
        dinnerLiverSpleen();
        use_familiar($familiar[comma chameleon]);
        cli_execute("maximize familiar weight");
    }
    nonlocationBasedWeakMonsters();
    step("phase: August Golem");
    augustGolem();
    set_property("backOverride","");
    step("phase: bulkFK reminisce");
    reminisce();
    step("phase: bulkFK glitch monster");
    if (get_property("_glitchMonsterFights") == 0 && have_item($item[\[glitch season reward name\]])){
        mimicPrep();
        main@preadventure( );
        eat($item[[glitch season reward name]]);
    }
    set_property("hatOverride","");
    step("phase: bulkFK god lobster");
    while (get_property("_godLobsterFights").to_int() < 3)
        godLobster();
    if (get_property("_molehillMountainUsed") == false){
        mimicPrep();
        main@preadventure( );
        use($item[molehill mountain]);
    }
    step("phase: bulkFK mimic egg");
    mimicEgg();
    set_property("backOverride",",equip retrocape (heck kill)");
    step("phase: bulkFK faxing");
    faxing();
    if (item_amount($item[shaking 4-D camera]) > 0){
        mimicPrep();
        main@preadventure( );
        use($item[shaking 4-D camera]);
    }
    set_property("backOverride","");
    if (my_class() == $class[seal clubber]){
        if (dayType() == 0 && fullness_limit() - my_fullness() >= 1){
            equip($item[devilbone corset]);
            equip($slot[acc3],$item[angelbone chopsticks]);
            if (fullness_limit() - my_fullness() >= 3)
                eat($item[eldritch mushroom pizza]);
            cli_execute("unequip devilbone corset; unequip angelbone chopsticks");
            cli_execute("ash import dinner;heavyWeightBooze()");
            cli_execute("unequip devilbone rosary;unequip angelbone dice;unequip devilbone greaves;unequip angelbone totem; familiar comma chameleon");
        }
        step("phase: bulkFK seals");
        seals();
    }
    eldritchFights();
    ptrackOnce("postFKD1");
    codpiece("none");
}

// ─── ENTRY ───────────────────────────────────────────────────────────────────

// Full free-kill run: FKPrep (skipped once the Yendorian express card is spent)
// then bulkFK. Individual phases are still reachable as `call StockingMimic.ash
// FKPrep` / `bulkFK`. Wrapped in try/finally so finisher() restores the account's
// mafia hooks / CCS / auto-recovery even if a phase aborts partway.
void main(){
    if (get_revision() < 29412)
        abort("Please update mafia to newer than 29412");
    try {
        starter();
        if (get_property("expressCardUsed") == "false"){
            if (get_property("_gitUpdated") == false)
                cli_execute("breakfast.ash");
            if (get_property("prusias_profitTracking_date") != today_to_string( ))
                cli_execute("ptrack add preprepD2");
            else if (dayType() == 0)
                ptrackOnce("preprepD1");
            set_property("inSpendAdv","true");
            set_property("script","FreeKill");
            FKPrep();
            if (dayType() == 0)
                ptrackOnce("postprepD1");
        }
        step("phase: grab stash stuff");
        if (available_amount($item[repaid diaper]) == 0)
            stashgrab($item[repaid diaper]);
        if (available_amount($item[buddy bjorn]) == 0){
            stashgrab($item[buddy bjorn]);
            if (available_amount($item[buddy bjorn]) > 0)
                cli_execute("bjornify Misshapen Animal Skeleton");
        }
        if (dayType() == 0)
            bulkFKD1();
        if (dayType() == 1)
            bulkFKD2();
    } finally {
        finisher();
    }
}
