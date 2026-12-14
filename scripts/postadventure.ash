import iotm.ash;

// ─── postadventure.ash ───────────────────────────────────────────────────────
// afterAdventureScript for the farto / free-kill environment.
//   main()     -- every turn: postAdv() always, then spendAdv() once when
//                 adventures remain and no free-kill run already owns the turn.
//   postAdv()  -- per-turn upkeep and safety aborts.
//   spendAdv() -- burns the turn on whatever quest / delay task is next.
// The per-quest helpers below are also called by name from farto.ash and
// StockingMimic.ash, so their names and signatures are frozen.

// ─── GLOBALS ─────────────────────────────────────────────────────────────────

// Zone mafia last adventured in; compared against adventureAbortMessages.
string lastAdv = get_property("lastAdventure");

// "stuck" last-adventure zones -> postAdv() aborts with the mapped message.
string [string] adventureAbortMessages = {
    "Poisoned Spleen": "Spleen Poisoned",
    "Bloated and Nauseous": "Overfull",
    "Drunken Stupor": "Overdrunk"
};

// ─── SHARED HELPERS ──────────────────────────────────────────────────────────

monster targetS(){
    if (item_amount($item[synthetic dog hair pill]) < 30)
        return $monster[grizzled survivor];
    int [monster] dropValue = {
        $monster[Sloppy Seconds Burger] : mall_price($item[Meat-inflating powder]) * 20,
        $monster[Red butler] : mall_price($item[glark cable]) * 30 + mall_price($item[red box]) * 15,
        $monster[vibrating demon] : mall_price($item[black sunglasses case]) * 0
    };
    int highValue = 0;
    monster highMonster = $monster[Sloppy Seconds Burger];
    foreach mon, value in dropValue{
        if (value > highValue){
            highValue = value;
            highMonster = mon;
        }
    }
    return highMonster;
}

// Equip the sword of s words and sniff targetS() so the sword drop lines up.
void swordPrep(){
    if (item_amount($item[1950 Vampire Vintner wine]) == 0 && get_property("vintnerCharge").to_int() > 0){
        altFam($familiar[vampire vintner]);
    }else if (get_property("_mapToACandyRichBlockDrops").to_int() == 0){
        altFam($familiar[jill-of-all-trades]);
    } else {
        set_property("famOverride","sword of s words");
        use_familiar($familiar[sword of s words]);
        monster target = targetS();
        int loopCount = 0;
        while (get_property("swordOfSWordsMonster").to_int() != target.to_int()){
            if (loopCount++ > 20)
                abort("swordPrep: looped over 20 times with no progress -- probably out of " + target + " reminisces");
            set_property("killThisGuy", target.to_int().to_string());
            set_property("swordSniff","true");
            cli_execute("reminisce " + target);
        }
        set_property("killThisGuy","");
        set_property("swordSniff","false");
    }
}

// Free-run with the Stomping Boots while bander runaways remain, otherwise fall
// back to the sword of s words.
void runawayOrSword(){
    if (get_property("_banderRunaways").to_int() < (my_familiar().familiar_weight() + weight_adjustment( ))/5)
        altFam($familiar[Pair of Stomping Boots]);
    else
        swordPrep();
}

// Clear whichever of the two common non-combat debuffs are currently up.
void uneffectDebuffs(){
    if (have_effect($effect[Coated in Slime]) > 0)
        camo();
    if (have_effect($effect[chilled to the bone]) > 0)
        use($item[hot Dreadsylvanian cocoa]);
}

// Jump into a fight with monid via the crepe paper parachute cape. The fight is
// left open; callers run_combat() or let the next adventure pick it up.
void parachuteTo(int monid){
    visit_url("inventory.php?action=parachute");
    visit_url("choice.php?option=1&whichchoice=1543&monid=" + monid);
}

// Pick the accessory to burn a delay turn on: club-em wanderer > "I Voted!" > spring shoes.
void delayPrep(){
    if (get_property("clubEmNextWeekMonster") != "" && total_turns_played() >= get_property("clubEmNextWeekMonsterTurn").to_int() + 8){
        set_property("mainOverride",", equip legendary seal-clubbing club");
        set_property("famOverride","sword of s words");
        if (dayType() == 0)
            cli_execute("debug on");
    } else if (item_amount($item[&quot;I Voted!&quot; sticker]) > 0 && total_turns_played()%11 == 1
        && get_property("lastVoteMonsterTurn").to_int() < total_turns_played() && get_property("_voteFreeFights").to_int() < 3)
        set_property("acc3Override",", equip I voted");
    else if (have_effect($effect[everything looks green]) == 0 && dayType() == 0){
        if (get_property("_dartsLeft").to_int() == 0)
            set_property("acc1Override",", equip everfull dart holster");
        set_property("acc3Override",", equip spring shoes");
    } else if (get_property("cursedMagnifyingGlassCount").to_int() == 13 && get_property("_voidFreeFights").to_int() < 5){
        set_property("offOverride",", 1000 bonus cursed magnifying glass");
        set_property("maxOverride","item drop");
        if (dayType() == 0)
            set_property("mainOverride",", equip legendary seal clubbing club");
        set_property("famOverride","sword of s words");
    }
}

// ─── QUEST LINES ─────────────────────────────────────────────────────────────

// One Friars turn toward the next missing infernal item (dodecagram / candles / butterknife).
void friars(){
    if (item_amount($item[dodecagram]) == 0){
        adv1($location[the dark neck of the woods],0,"");
    } else if (item_amount($item[box of birthday candles]) == 0){
        adv1($location[the dark heart of the woods],0,"");
    } else if (item_amount($item[eldritch butterknife]) == 0)
        adv1($location[the dark elbow of the woods],0,"");
}

// Drive the Hidden Temple unlock: the choiceAdventure props select tree-holed
// coin -> temple map -> sapling -> plant, then adventure the Spooky Forest.
void findHiddenTemple(){
    print("Farto: findHiddenTemple");
    if (get_property("questM16Temple") == "finished")
        return;
    uneffectDebuffs();
    runawayOrSword();
    set_property("maxOverride","-combat");
    if (item_amount($item[Spooky-Gro fertilizer]) == 0)
        cli_execute("acquire Spooky-Gro fertilizer");
    if (item_amount($item[tree-holed coin]) == 0 && item_amount($item[Spooky Temple map]) == 0){
        set_property("choiceAdventure502","2");
        set_property("choiceAdventure505","2");
    } else if (item_amount($item[Spooky Temple map]) == 0){
        set_property("choiceAdventure502","3");
        set_property("choiceAdventure506","3");
        set_property("choiceAdventure507","1");
    } else if (item_amount($item[spooky sapling]) == 0){
        set_property("choiceAdventure502","1");
        set_property("choiceAdventure503","3");
        set_property("choiceAdventure504","3");
    } else {
        use($item[Spooky Temple map]);
    }
    adv1($location[the spooky forest]);
    set_property("maxOverride","");
}

// One Black Forest turn toward the blackbird. On the 4th NC turn, equip the CCS
// cane and pause for a manual check that the sword NC fired.
void blackForest(){
    print("Farto: black forest");
    set_property("maxOverride","combat");
    cli_execute("acquire blackberry galoshes");
    set_property("acc3Override",", equip blackberry galoshes");
    if (item_amount($item[reassembled blackbird]) == 0)
        set_property("famOverride","reassembled blackbird");
    else 
        swordPrep();
    if (item_amount($item[sunken eyes]) == 1 && item_amount($item[broken wings]) == 1)
        cli_execute("acquire reassembled blackbird");
    if ((item_amount($item[sunken eyes]) == 1 && item_amount($item[broken wings]) == 0) || (item_amount($item[sunken eyes]) == 0 && item_amount($item[broken wings]) == 1))
        set_property("acc2Override",", equip peridot of peril");
    if ($location[the black forest].last_noncombat_turns_spent == 4)
        set_property("mainOverride",", equip candy cane sword cane");
    adv1($location[the black forest]);
    clearOverrides();
}

// Finish the Guild muscle challenge (Cobb's Knob outskirts). No-op once finished.
void outskirts() {
    print("Farto: Outskirts");
    if (get_property("questG09Muscle") == "finished" && get_property("questL05Goblin") != "started")
        return;
    runawayOrSword();
    set_property("unconditionalOverride", get_property("famOverride") != "sword of s words" && get_property("_spikolodonSpikeUses").to_int() < 5
        ? "familiar weight,equip parka (spikolodon),-familiar" : "");
    if (get_property("questG09Muscle") == "unstarted")
        visit_url("guild.php?place=challenge");
    if (get_property("questG09Muscle") == "started")
        adv1($location[The Outskirts of Cobb's Knob]);
    else if (get_property("questL05Goblin") == "started"){
        if (available_amount($item[Knob Goblin Encryption Key]) > 0)
            use ($item[Cobb's Knob map]);
        else
            adv1($location[The Outskirts of Cobb's Knob]);
    }
    visit_url("guild.php?place=challenge");
    visit_url("guild.php?place=paco");
    run_choice(1);
    set_property("unconditionalOverride","");
    set_property("famOverride","");
}

int backstageCount(int side){
    boolean [item] gifts = $items[gin-soaked blotter paper, beer-scented teddy bear, giant marshmallow];
    if (side == 2)
        gifts = $items[booze-soaked cherry, comfy pillow, sponge cake];
    int n;
    foreach it in gifts
        n += item_amount(it);
    return n;
}

record svenGift {
    string member;
    item fallback;
};

svenGift [item] svenGifts = {
    $item[beer-scented teddy bear]: new svenGift("Stinkface", $item[gin-soaked blotter paper]),
    $item[booze-soaked cherry]:     new svenGift("Flargwurm", $item[sponge cake]),
    $item[comfy pillow]:            new svenGift("Jim",       $item[sponge cake]),
    $item[giant marshmallow]:       new svenGift("Bognort",   $item[gin-soaked blotter paper])
};

// Wear the snowman hat for the next fight while the day's Place Your Hat uses last.
// sauceFight casts it on demons the free run didn't get us out of.
void snowmanHatPrep(){
    if (available_amount($item[snowman-enchanting tophat]) > 0 && get_property("_snowmanHatPlaceUsed").to_int() < 3)
        set_property("hatOverride",", equip snowman-enchanting tophat");
}

void azazelUnicornQuest(){
    print("Farto: Azazel Quest");
    if (get_property("questM10Azazel") != "finished"){
        uneffectDebuffs();
        if (get_property("questL06Friar") == "started")
            visit_url("friars.php?action=friars");
        location [item] friarItemLocations = {
            $item[dodecagram]: $location[the dark neck of the woods],
            $item[box of birthday candles]: $location[the dark heart of the woods],
            $item[eldritch butterknife]: $location[the dark elbow of the woods]
        };
        foreach friarItem in friarItemLocations {
            while (item_amount(friarItem) == 0 && get_property("questL06Friar") == "step1"){
                if (get_property("questL05Goblin") == "started" && get_property("noncombatForcerActive") == false && get_property("_spikolodonSpikeUses").to_int() < 5) {
                    outskirts();
                } else {
                    set_property("maxOverride","-combat");
                    if (get_property("noncombatForcerActive") == false)
                        swordPrep();
                    adv1(friarItemLocations[friarItem],0,"");
                }
            }
        }
        if (get_property("questL06Friar") == "step2")
            visit_url("friars.php?action=ritual");
        if (get_property("questL06Friar") == "finished"){
            //BC of the combat buffs, which is unusual, doing all at once
            if ((backstageCount(1) < 2 || backstageCount(2) < 2) && item_amount($item[Azazel's unicorn]) == 0){
                if (have_effect($effect[Patent Aggression]) == 0){
                    set_property("maxOverride","-combat");
                    swordPrep();
                    snowmanHatPrep();
                    adv1($location[Infernal Rackets Backstage],0,"");
                    set_property("hatOverride","");
                }
            } else if (available_amount($item[observational glasses]) == 0){
                set_property("maxOverride","combat");
                swordPrep();
                if (have_effect($effect[Apriling Band Battle Cadence]) == 0 && total_turns_played() >= get_property("nextAprilBandTurn").to_int())
                    cli_execute("aprilband effect c");
                if (numeric_modifier("combat rate") < 35)
                    cli_execute("gain 30 combat rate 100 spendperturn");
                snowmanHatPrep();
                adv1($location[The Laugh Floor],0,"");
                set_property("hatOverride","");
            }
        }
    }
    if (available_amount($item[Azazel's unicorn]) == 0 && backstageCount(1) >= 2 && backstageCount(2) >= 2){
        visit_url("pandamonium.php?action=sven");
        foreach gift, sg in svenGifts {
            visit_url("pandamonium.php?action=sven");
            item give = item_amount(gift) > 0 ? gift : sg.fallback;
            visit_url("pandamonium.php?action=sven&bandmember=" + sg.member + "&togive=" + to_int(give) + "&preaction=try");
        }
    }
    if (available_amount($item[Azazel's unicorn]) > 0 && available_amount($item[observational glasses]) > 0){
        if (stockOnSteelOrgan())
            abort("add crimbo prep");
        cli_execute("equip acc3 observational glasses; acquire 5 bus pass; acquire 5 imp air");
        visit_url("pandamonium.php?action=moan");
        visit_url("pandamonium.php?action=moan");
        visit_url("pandamonium.php?action=mourn");
        visit_url("pandamonium.php?action=mourn&preaction=observe");
        visit_url("pandamonium.php?action=temp");
        if (item_amount($item[steel margarita]) > 0)
            drink($item[steel margarita]);
    }
}

// Grind Zeppelin Protesters up to step2: mood sleaze, keep Lucky! going while
// under 80 protesters, and abort if sleaze damage can't one-shot them.
void unlock_zeppelin(){
    string ron = get_property("questL11Ron");
    if (ron == "step2" || ron == "step3" || ron == "step4" || ron == "finished"
        || !can_adventure($location[A Mob of Zeppelin Protesters]))
        return;
    cli_execute("maximize sleaze damage, sleaze spell damage, equip candy cane sword cane");
    foreach ef in $effects[Bendin' Hell,Belch the Rainbow&trade;,Amorous,Blood-Gorged,Sleazy Hands,Benetton's Medley of Diversity,Greasy Peasy,Takin' It Greasy,Cuts Like a Lightly-Buttered Knife,Colorful Gratitude,Sleazy Weapon,Stained,Crud&eacute;,Improprie Tea,Boschface,All Glory To the Toad,Herder\, Bitter\, Fester\, Stranger,Yoloswagyoloswag,Why So Serious?]{
        if ((numeric_modifier("sleaze damage")+numeric_modifier("sleaze spell damage")) >= 1600)
            break;
        if (to_skill(ef) != $skill[none] && !have_skill(to_skill(ef)))
            continue;
        if (have_effect(ef) == 0)
            castEffect(ef);
    }
    while(get_property("questL11Ron") != "step2"){
        set_property("unconditionalOverride","sleaze damage, sleaze spell damage, equip candy cane sword cane");
        if ((numeric_modifier("sleaze damage")+numeric_modifier("sleaze spell damage")) < 1596 && to_int(get_property("zeppelinProtestors")) < 80)
            abort("Buff up to 1600 sleaze damage to unlock zeppelin");
        if (to_int(get_property("zeppelinProtestors")) < 80 && have_effect($effect[lucky!]) == 0)
            getLucky();
        adv1($location[A Mob of Zeppelin Protesters]);
    }
    set_property("unconditionalOverride","");
}

void level11Sprint(){
    boolean allLooksUp = have_effect($effect[everything looks red]) > 3 && have_effect($effect[everything looks yellow]) > 3 && have_effect($effect[everything looks green]) > 3;
    if (!allLooksUp && my_adventures() >= 60)
        return;
    if (get_property("questM16Temple") != "finished")
        return;
    if (get_property("questL11Black") == "step2"){
        retrieve_item($item[forged identification documents]);
        if (item_amount($item[bitchin' meatcar]) == 0)
            retrieve_item($item[bitchin' meatcar]);
        adv1($location[The Shore, Inc. Travel Agency]);
    } else if (get_property("questL11Worship") == "step1" || get_property("questL11Worship") == "step2"){
        use($item[stone wool]);
        set_property("famOverride","peace turkey");
        if (item_amount($item[the Nostril of the Serpent]) == 0 && get_property("questL11Worship") != "step2"){
            set_property("choiceAdventure582","1");
            set_property("choiceAdventure579","2");
            while (have_effect($effect[Stone-Faced]) > 0)
                adv1($location[the hidden temple]);
        } else {
            set_property("choiceAdventure582","2");
            while (have_effect($effect[Stone-Faced]) > 0){
                adv1($location[the hidden temple]);
                visit_url("main.php");
                run_choice(-1);
            }
        }
    }
    unlock_zeppelin();
    if (get_property("questL11Worship") == "step3" && get_property("questL11Spare") == "unstarted"){
        while(get_property("questL11Spare") == "unstarted"){
            cli_execute("acquire antique machete;equip weapon antique machete");
            set_property("maxOverride","familiar exp, -weapon");
            set_property("mainOverride"," ");
            set_property("famOverride","chest mimic");
            adv1($location[An Overgrown Shrine (Southeast)]);
        }
        set_property("maxOverride","");
        set_property("mainOverride","");
    }
}

// ─── SHADOW RIFT ─────────────────────────────────────────────────────────────

boolean srChoiceGear(boolean orreryDamage){
    if (get_property("encountersUntilSRChoice").to_int() != 0)
        return false;
    string target = get_property("rufusQuestTarget");
    if (target == "shadow scythe" || target == "shadow spire")
        set_property("acc2Override",", equip Drunkula's ring of haze");
    else if (target == "shadow orrery"){
        use($item[null-day exploit]);
        if (orreryDamage)
            set_property("unconditionalOverride","prismatic damage, elemental damage");
    }
    set_property("acc3Override",", equip congressional medal");
    return true;
}

// Run one Rufus / Shadow Rift turn, equipping the gaze / bat-wings / entity gear the quest needs.
void shadowRealm(){
    set_property("maxOverride","item drop");
    if (to_int(get_property("_batWingsSwoopUsed")) < 11)
        set_property("backOverride",", equip bat wings");
    else
        set_property("backOverride","");
    if (get_property("questRufus") == "unstarted"){
        use($item[closed-circuit pay phone]);
    }
    if (get_property("questRufus") == "started"){
        srChoiceGear(true);
        adv1($location[Shadow Rift (The Misspelled Cemetary)]);
        set_property("unconditionalOverride","");
        set_property("acc3Override","");
    }
    if (srChoiceGear(false))
        adv1($location[Shadow Rift (The Misspelled Cemetary)]);
    if (get_property("questRufus") == "step1" && get_property("_shadowAffinityToday") == "true") {
        use($item[closed-circuit pay phone]);
        adv1($location[Shadow Rift (The Nearby Plains)]);
    }
}

// ─── SCREECH / PHYLUM BANISHES ───────────────────────────────────────────────

// Banish all three pygmy types out of the Hidden Bowling Alley (11 drunk-pygmy
// banishes), swapping in the middle-finger ring / spring shoes as each is needed.
void drunkPygmy(){
    set_auto_attack(0);
    if (get_property("questL11Spare") == "unstarted")
        adv1($location[An Overgrown Shrine (Southeast)]);
    cli_execute("acquire 11 bowl of scorpions");
    if (to_int(get_property("_drunkPygmyBanishes")) < 11){
        set_property("maxOverride","familiar exp");
        if (!($strings[chest mimic, cooler yeti] contains get_property("famOverride"))){
            if (get_property("screechCombats").to_int() > 0)
                set_property("famOverride","patriotic eagle");
            else
                set_property("famOverride","cooler yeti");
        }
        string banishedList = get_property("banishedMonsters");
        set_property("acc3Override", contains_text(banishedList,"pygmy bowler") ? "" : ", equip mafia middle finger ring");
        set_property("acc2Override", contains_text(banishedList,"pygmy orderlies") ? "" : ", equip spring shoes");
        set_property("offOverride",", 1000 bonus cursed magnifying glass");
        if (to_int(get_property("_drunkPygmyBanishes")) == 10)
            set_property("famEquipOverride",", equip miniature crystal ball");
        if (!contains_text(banishedList,"pygmy janitor"))
            abort("Banish pygmy janitors with ice house");
        cli_execute("closet put * bowling ball");
        adv1($location[The Hidden Bowling Alley]);
        if (to_int(get_property("_drunkPygmyBanishes")) == 11 && crystalBall($location[The Hidden Bowling Alley], $monster[drunk pygmy])){
            retrieve_item(1, $item[bowl of scorpions]);
            adv1($location[The Hidden Bowling Alley]);
        }
    }
    set_property("maxOverride","");
    set_property("famOverride","");
    set_property("offOverride","");
    set_property("famEquipOverride","");
}

// Clear the ziggurat lianas with a candy-cane-sword machete, then pop the shrine NC.
void lianas(){
    if (get_property("zigguratLianas") == "0"){
        foreach loc in $locations[An Overgrown Shrine (Northeast),An Overgrown Shrine (Southwest),An Overgrown Shrine (Southeast),An Overgrown Shrine (Northwest),A Massive Ziggurat]{
            int n;
            while (loc.turns_spent < 3 && n < 3) {
                if (!have_equipped($item[antique machete]))
                    cli_execute("acquire antique machete;equip weapon antique machete");
                set_property("maxOverride","familiar exp, -weapon");
                set_property("mainOverride"," ");
                if (!($strings[chest mimic, cooler yeti] contains get_property("famOverride"))){
                    if (get_property("screechCombats").to_int() > 0)
                        set_property("famOverride","patriotic eagle");
                }
                n += 1;
                adv1(loc);
            }
        }
        adv1($location[A Massive Ziggurat]);
    }
    if (get_property("_candyCaneSwordOvergrownShrine") == "false"){
        cli_execute("equip candy cane sword cane");
        visit_url("adventure.php?snarfblat=348");
        run_choice(-1);
    }
    set_property("maxOverride","");
    set_property("famOverride","");
    set_property("mainOverride","");
}

void screechRefresh(){
    if (!can_adventure($location[An Overgrown Shrine (Northeast)]))
        return;
    int stuckLoops = 0;
    while (get_property("screechCombats").to_int() > 0){
        int screechBefore = get_property("screechCombats").to_int();
        int turnsBefore = total_turns_played();
        set_auto_attack(0);
        if (to_int(get_property("_drunkPygmyBanishes")) < 11)
            drunkPygmy();
        else
            lianas();
        if (get_property("screechCombats").to_int() < screechBefore || total_turns_played() > turnsBefore){
            stuckLoops = 0;
        } else {
            stuckLoops += 1;
            if (stuckLoops > 2)
                abort("screechRefresh: stuck with " + screechBefore + " screech combats left and no turns being spent");
        }
    }
}

void screechPrep(){
    set_property("subscript","screech");
    set_auto_attack(0);
    set_property("famOverride","patriotic eagle");
    set_property("maxOverride","ml, -10 familiar weight, -equip drunkula's wineglass,-equip backup camera");
}

void screechDone(){
    set_property("subscript","");
    set_auto_attack(get_property("combatMacroID").to_int());
}

void constructBanish(){
    if (get_property("_cyberFreeFights").to_int() >= 10)
        return;
    if (dayType() == 0)
        return;
    if (get_property("screechCombats").to_int() > 0 && !contains_text(get_property("banishedPhyla"),"construct")){
        screechRefresh();
    }
    use_familiar($familiar[patriotic eagle]);
    while (get_property("screechCombats") == "0" && !contains_text(get_property("banishedPhyla"),"construct")){
        screechPrep();
        set_property("acc3Override",",equip spring shoes");
        string famEquip = get_property("famEquipOverride");
        set_property("famEquipOverride",", equip little bitty bathysphere");
        try {
            adv1($location[Madness Bakery],0,"");
        } finally {
            set_property("famEquipOverride",famEquip);
        }
        set_property("acc3Override","");
    }
    set_property("subscript","");
    if (get_property("_cyberFreeFights").to_int() == 10)
        clearOverrides();
}

// Screech-banish the beast phylum in the Bat Hole; assumes the eagle is already charged.
void banishBeast(){
    if (contains_text(get_property("banishedPhyla"),"beast"))
        return;
    if (patrioticDelays() < 11 && dayType() == 1)
        abort("Script out alternate banishing for gingerbread");
    screechRefresh();
    screechPrep();
    if (get_property("screechCombats").to_int() == 0){
        retrieve_item($item[peppermint parasol]);
        adv1($location[The Bat Hole Entrance]);
    } else
        abort("Need to recharge patroitic eagle");
    screechDone();
}

// Screech-banish the fish phylum in the Briniest Deepests; assumes the eagle is already charged.
void banishFish(){
    if (contains_text(get_property("banishedPhyla"),"fish"))
        return;
    screechRefresh();
    screechPrep();
    if (get_property("screechCombats").to_int() == 0){
        if (have_effect($effect[Wet Willied]) == 0){
            set_property("famEquipOverride",", equip little bitty bathysphere");
        }
        if (have_effect($effect[fishy]) == 0)
            use($item[fishy pipe]);
        if (have_effect($effect[driving waterproofly]) == 0){
            set_property("backOverride",", equip Elf Guard SCUBA tank");
            equip($slot[back], $item[Elf Guard SCUBA tank]);
        }
        retrieve_item($item[peppermint parasol]);
        adv1($location[The briniest deepests]);
    } else
        abort("Need to recharge patroitic eagle");
    set_property("famEquipOverride","");
    set_property("backOverride","");
    screechDone();
}

// ─── TURN SPENDERS (spendAdv) ────────────────────────────────────────────────

void ELKPrep(){
    if (have_effect($effect[everything looks yellow]) == 0 && (my_adventures() > 100 || dayType() == 1))
        set_property("shirtOverride",",equip parka (dilophosaur)");
    else if (have_effect($effect[everything looks red]) == 0 && (bullseyeReady() + get_property("_dartsLeft").to_int()) >= 3 && (my_adventures() > bullseyeCooldown() || dayType() == 1))
        set_property("acc1Override",", equip everfull dart holster");
}

// Fight the cookbookbat quest monster. Route depends on which free banish is up
// (spring shoes / june cleaver / peridot bander); the CCS is always restored on exit.
void cookbookbat(){
    if (get_property("_cookbookbatQuestMonster") != ""){
        set_property("famOverride","cookbookbat");
        location CBBLoc = to_location(get_property("_cookbookbatQuestLastLocation"));
        if (CBBLoc.zone == "Memories")
            return;
        monster CBBMon = to_monster(get_property("_cookbookbatQuestMonster"));
        if (have_effect($effect[everything looks green]) == 0 && have_effect($effect[Everything looks Beige]) == 0 && have_item($item[Crepe paper parachute cape])){
            set_property("acc1Override",", equip spring shoes");
            equip($slot[acc2],$item[spring shoes]);
            set_property("battleAction", "skill spring away");
            visit_url("adventure.php?snarfblat=" + to_int(CBBLoc));
            if (get_property("lastEncounter") == get_property("_cookbookbatQuestMonster")){
                set_property("battleAction", "skill saucegeyser");
                run_combat();
            } else {
                run_combat();
                set_property("battleAction", "attack with weapon");
                parachuteTo(to_int(CBBMon));
                run_combat();
                set_property("battleAction", "custom combat script");
            }
        } else if (get_property("_juneCleaverFightsLeft") == 0 && have_effect($effect[Everything looks Beige]) == 0 && have_item($item[Crepe paper parachute cape])){
            set_property("mainOverride",", equip june cleaver");
            adv1(CBBLoc);
            parachuteTo(to_int(CBBMon));
            run_combat();
            set_property("battleAction", "custom combat script");
        } else if (!contains_text(get_property("_perilLocations"), to_string(to_int(CBBLoc))) && CBBLoc!= $location[the primordial soup]){
            set_property("acc1Override",", equip peridot of peril");
            set_property("choiceAdventure1557","1&bandersnatch=" + to_int(CBBMon));
            adv1(CBBLoc,0,"");
        }
    }
    set_property("battleAction", "custom combat script");
    set_property("mainOverride","");
    set_property("famOverride","");
    set_property("acc1Override","");
}

// Spend a Book of Facts wish by adventuring a class-specific zone with a peridot
// bandersnatch onto the mapped monster id; the patriotic eagle carries an RWB
// wish when Everything Looks Red White and Blue is down.
void BoFaWish(){
    int [string] wish_map;
    if (my_class() == $class[accordion thief]){
        wish_map = {
            "280":	1160,
            "242":	981,
            "441":	1751,
            "389":	375,
            "243":	977
        };
    } else if (my_class() == $class[pastamancer]){
        wish_map = {
            "33":	48,
            "58":	185,
            "264":	185
        };
    } else if (my_class() == $class[seal clubber]){
        wish_map = {
            "260":	1063,
            "441":	1754,
            "384":	1529
        };
    } else {
        abort();
    }
    foreach loc in wish_map{
        if ((!contains_text(get_property("_perilLocations"),loc) || get_property("rwbLocation") == to_location(to_int(loc))) && can_adventure(to_location(to_int(loc)))){
            set_property("acc1Override",", equip peridot of peril");
            set_property("choiceAdventureScript","");
            set_property("choiceAdventure1557","1&bandersnatch=" + wish_map[loc]);
            try{
                adv1(to_location(to_int(loc)));
            } finally {
                set_property("famOverride","");
                set_property("acc1Override","");
                set_property("choiceAdventureScript","generalChoice.ash");
                set_property("BoFaWishRWB","false");
            }
            return;
        }
    }
}

void shrunkenDoughbat(){
    if (get_property("shrunkenHeadZombieMonster") != "" || !have_item($item[shrunken head]))
        return;
    if (!can_adventure($location[Guano Junction]))
        abort("Can't adventure in Guano Junction.");
    set_property("unconditionalOverride","monster level, equip shrunken head");
    if (!(periledLocations() contains $location[Guano Junction]))
        set_property("unconditionalOverride",get_property("unconditionalOverride") + ", equip peridot of peril");
    if (have_effect($effect[everything looks yellow]) == 0)
        set_property("unconditionalOverride",get_property("unconditionalOverride") + ",equip parka (dilophosaur)");
    else if (have_effect($effect[everything looks red]) == 0)
        set_property("unconditionalOverride",get_property("unconditionalOverride") + ", equip everfull dart holster");
    set_property("famOverride","sword of s words");
    adv1($location[Guano Junction]);
    clearOverrides();
}

familiar bonusFam(){ //add CBB
    if (get_property("_mapToACandyRichBlockDrops").to_int() < 1)
        return $familiar[jill-of-all-trades];
    return $familiar[mini kiwi];
}

void chargeFams(){
    if (!can_adventure($location[An Overgrown Shrine (Southeast)]))
        return;
    set_property("maxOverride","familiar weight");
    adv1($location[An Overgrown Shrine (Southeast)]);
    use_familiar(bonusFam());
    equip($item[antique machete]);
    parachuteTo(1426);
    if (my_spleen_use() > 15)
        equip($item[angelbone totem]);
}

record lowDropTarget {
    monster mon;
    item drop;
    float value;
};

monster lowDrop(){
    lowDropTarget[int] targets;
    foreach mon in $monsters[Gurgle the Turgle, nutmeg anemone, kelpie (lady form),
            kelpie (horse form), Yuleviathan, peppermint eel, Crimbylow, Tin of Submardines,
            gingerbread maw, icingfish, giant potato, moai, messenger RNA, Section 11, Norwhal]{
        lowDropTarget best = new lowDropTarget(mon, $item[none], -1);
        foreach idx, rec in item_drops_array(mon){
            // rec.rate is a float; 0 means mafia doesn't know the rate, not a rare drop.
            if (rec.rate <= 0 || rec.rate >= 1 || !rec.drop.tradeable)
                continue;
            float value = max(0, mall_price(rec.drop)) * rec.rate / 100.0;
            if (value > best.value)
                best = new lowDropTarget(mon, rec.drop, value);
        }
        if (best.drop != $item[none])
            targets[count(targets)] = best;
    }
    if (count(targets) == 0)
        abort("lowDrop(): none of the target monsters are in the locket");
    sort targets by -value.value;
    foreach idx, t in targets{
        print("lowDrop: " + t.mon + " -> " + t.drop + " (" + t.value.to_int()
            + " per fight, " + shop_amount(t.drop) + " in store)", "blue");
    }
    foreach idx, t in targets{
        if (shop_amount(t.drop) > 0)
            continue;
        return t.mon;
    }
    return targets[0].mon;
}

void forceNoncombats(){
    uneffectDebuffs();
    NCforce(true);
    if (get_property("questM16Temple") != "finished" && get_property("seaAftercore") == "true"){
        while (get_property("noncombatForcerActive") == "true" && get_property("questM16Temple") != "finished")
            findHiddenTemple();
    } else if ((get_property("questL06Friar") == "started" || get_property("questL06Friar") == "step1") && dayType() == 0 && get_property("seaAftercore") == "true"){
        if (get_property("questL06Friar") == "started")
            visit_url("friars.php?action=friars");
        while (get_property("noncombatForcerActive") == "true" && (get_property("questL06Friar") == "started" || get_property("questL06Friar") == "step1")){
            friars();
        }
    } else if (get_property("noncombatForcerActive") == "true"){
        if (dayType() == 1)
            cli_execute("ash import farto;shadowRealmNCForce()");
        else   
            abort("Have NCForces that should have been spent. This is a bug. Let FS know");
    }
}

// ─── PER-TURN UPKEEP (postAdv) ───────────────────────────────────────────────

// Burn the day's Law of Averages on a farming day (dayType 1) once under 98 adventures.
void lawOfAverages(){
    if (my_adventures() < 98 && get_property("_lawOfAveragesUsed") == "0" && dayType() == 1 && have_item($item[law of averages]))
        use($item[law of averages]);
}

// Spend built-up sweat: booze first (also clears inebriety), otherwise Sweat-Ade
// once pantsgiving is maxed and it is worth the turn.
void sweatpants(){
    if (get_property("_sweatOutSomeBoozeUsed").to_int() < 3 && my_inebriety() > 1 && get_property("sweat").to_int() >= 25)
        use_skill($skill[sweat out some booze]);
    else if (to_int(get_property("_pantsgivingCount")) >= 500 && ((dayType() == 0 && my_adventures() > 100) || dayType() == 1) && get_property("sweat").to_int() >= 90){
        use_skill($skill[Make Sweat-Ade]);
    }
    if (my_inebriety() > 1){
        if (get_property("_sobrieTeaUsed") != "true" && dayType() == 0){
            use($item[cuppa sobrie tea]);
        } else if (get_property("_syntheticDogHairPillUsed") != "true")
            use($item[synthetic dog hair pill]);
    }
}

boolean setupVykea(){
    if (get_property("_VYKEACompanionLevel").to_int() > 0)
        return true;

    if (!retrieve_item(1,$item[VYKEA hex key]))
        return false;

    return cli_execute("create level 5 couch");
}

// Send the autumn-aton to the next zone that still grants an upgrade (parsing the
// use page for the option ids), preferring anything but the Shadow Rift, then the
// Shadow Rift, then noob cave as a fallback.
void upgradeAutumnaton(){
    use($item[autumn-aton]);
    string [string] upgradeLocation = {
        "mid indoor":"rightleg1",
        "low underground":"leftleg1",
        "mid outdoor":"rightarm1",
        "low indoor":"leftarm1",
        "high underground":"collectionprow1"
    };

    string autumnOptions = visit_url("inv_use.php?" + my_hash() + "&which=3&whichitem=10954");

    location [int] offered;
    boolean riftOffered;
    matcher m = create_matcher(
        "<option\\s+value=\"([0-9]+)\">\\s*([^<]+?)\\s*</option>",
        autumnOptions
    );
    while (m.find()) {
        location loc = to_location(to_int(m.group(1)));
        offered[count(offered)] = loc;
        if (loc == $location[Shadow Rift (The Misspelled Cemetary)])
            riftOffered = true;
    }

    foreach i, loc in offered {
        string part = upgradeLocation[loc.difficulty_level + " " + loc.environment];
        if (part == "" || contains_text(get_property("autumnatonUpgrades"), part) || contains_text(loc.to_string(), "Shadow Rift"))
            continue;
        cli_execute("autumnaton send " + loc);
        return;
    }
    cli_execute("autumnaton send " + (riftOffered ? "Shadow Rift" : "noob cave"));
}

void freeKillTurnGuard(){
    if (get_property("script") != "FreeKill" || my_location() == $location[the hidden temple])
        return;
    if (get_property("LastFKTurn").to_int() + 50 < total_turns_played()){
        set_property("LastFKTurn",total_turns_played());
    } else if (get_property("LastFKTurn") != total_turns_played()){
        set_property("LastFKTurn",total_turns_played());
        abort("accidental turn spent during free kill");
    }
}

record boneStep {
    item gear;
    slot sl;
    string skip;
};

boneStep [int] boneSteps = {
    0: new boneStep($item[angelbone chopsticks], $slot[acc3], ""),
    1: new boneStep($item[devilbone greaves],    $slot[none], ""),
    2: new boneStep($item[devilbone corset],     $slot[none], ""),
    3: new boneStep($item[none],                 $slot[none], ""),
    4: new boneStep($item[devilbone rosary],     $slot[acc2], "forest"),
    5: new boneStep($item[angelbone totem],      $slot[none], "village,castle"),
    6: new boneStep($item[angelbone dice],       $slot[acc1], "")
};

void endOfDayHandling(){
    if (my_adventures() != 0)
        return;
    if (have_equipped($item[drunkula's wineglass]))
        return;
    if (!($strings[solobop, 6-kiss, coat, stick,TTT] contains get_property("script")))
        return;
    string sub = get_property("subscript");
    foreach i, bs in boneSteps {
        if (bs.skip != "" && contains_text("," + bs.skip + ",", "," + sub + ","))
            continue;
        if (bs.gear == $item[none]){
            if (my_familiar() == $familiar[stooper])
                continue;
            use_familiar($familiar[stooper]);
        } else {
            if (have_equipped(bs.gear))
                continue;
            if (bs.sl == $slot[none])
                equip(bs.gear);
            else
                equip(bs.sl, bs.gear);
        }
        cli_execute("refresh all; CONSUME ALL");
        return;
    }
    if (my_inebriety() == inebriety_limit() && dayType() == 1) {
        cli_execute("CONSUME NIGHTCAP");
        cli_execute("equip drunkula's wineglass; unequip devilbone rosary; unequip angelbone dice; familiar cookbookbat");
    }
}

void postAdvCore(){
    if (contains_text(visit_url("main.php"),"You're fighting"))
        run_combat();
    set_property("NCtoC","false");
    if (get_property("_lastCombatLost") == "true" && get_property("noncombatForcerActive") != "true" && LastAdvTxt().contains_text("Round 1") && my_location() != $location[the outer compound] && last_monster() != $monster[flaming monstera] && last_monster() != $monster[leaviathan] && last_monster() != $monster[flaming leaflet]){
        cli_execute("cast tongue;cast cannel");
        abort("It appears you lost the last combat, look into that");
    }
    if (have_effect($effect[beaten up]) > 0 )
        cli_execute("cast tongue of the walrus");
    if (adventureAbortMessages contains lastAdv)
        abort(adventureAbortMessages[lastAdv]);
    if (have_effect($effect[majorly poisoned]) > 0)
        cli_execute("uneffect majorly poisoned");
    if (get_property("_seadentWaveUsed") == "false"){
        if (dayType() == 0 && my_location() == $location[Cobb's Knob Treasury] && get_property("bladderMax") == "true" && get_property("lastAdventure") == "Cobb's Knob Treasury"){
            use_skill($skill[Sea *dent: Summon a Wave]);
        } else if (dayType() == 0 && contains_text(get_property("lastEncounter"),"gingerbread")){
            use_skill($skill[Sea *dent: Summon a Wave]);
        } else if (dayType() == 1 && contains_text(my_location().to_string(),"Shadow")){
            location flooded = my_location();
            use_skill($skill[Sea *dent: Summon a Wave]);
            if (get_property("_seadentWaveZone") == "Shadow Rift")
                set_property("_seadentWaveZone",flooded);
        }
    }
    if (item_amount($item[tiny stillsuit]) > 0 && have_familiar($familiar[tickle-me emilio]) && familiar_equipped_equipment($familiar[tickle-me emilio]) != $item[tiny stillsuit]){
        use_familiar($familiar[tickle-me emilio]);
        equip($item[tiny stillsuit]);
    }
    if (get_property("script") == "FreeKill"){
        dropEldritchAttunement();
        if (get_property("freeMeat").to_int() != my_meat( )){
            print ("FK meat profit of " + (my_meat( ) - get_property("freeMeat").to_int()));
        }
    }
    freeKillTurnGuard();
    lawOfAverages();
    if (get_property("_clanFortuneConsultUses").to_int() < 3 && is_online("OnlyFax"))
        clanFortune();
    if (get_property("autumnatonQuestLocation") == "" && item_amount($item[autumn-aton]) > 0){
        upgradeAutumnaton();
    }
    if (have_effect($effect[resined]) == 0)
        use($item[distilled resin]);
    if (get_property("trainsetPosition").to_int() >= get_property("lastTrainsetConfiguration").to_int() + 42 && get_workshed() == $item[model train set]){
        visit_url("campground.php?action=workshed");
        trainset();
    }
    if (get_property("_universeCalculated").to_int() < get_property("skillLevel144").to_int() && uniAdv <= my_adventures()
        && universe() == my_adventures()){
        visit_url("runskillz.php?action=Skillz&whichskill=144&targetplayer=0&quantity=1");
        visit_url("choice.php?whichchoice=1103&option=1&num="+uniInt);
    }
    if (get_property("_aug16Cast") == "false" && my_fullness() > 0)
        use_skill($skill[Aug. 16th: Roller Coaster Day!]);
    sweatpants();
    if (get_property("leprecondoInstalled") != "19,9,13,18" && to_int(get_property("_leprecondoRearrangements")) < 3){
        leprecondo("19,9,13,18,25");
    }
    if (get_property("_VYKEACompanionName") == "" && dayType() == 1)
        setupVykea();
    if (have_equipped($item[drunkula's wineglass]) && dayType() == 0)
        abort("Done for the day");
    if (my_inebriety() < inebriety_limit() && dayType() != 0 && get_property("familiarSweat").to_int() >= (my_inebriety() < 10 ? 358 : 449)){
        visit_url("inventory.php?"+my_hash()+"&action=distill");
        run_choice(1);
    }
    if (get_property("script") == "farto" && my_fullness() < fullness_limit() && dayType() == 1)
        cli_execute("CONSUME ORGANS 1 0 0");
    endOfDayHandling();
    if (get_property("script") == "FreeKill" && get_property("cursedMagnifyingGlassCount").to_int() == 13){
        aa("facsimile");
        set_property("maxOverride","familiar weight");
        set_property("offOverride",", 1000 bonus cursed magnifying glass");
        set_property("subscript","weakling");
        altFam($familiar[stocking mimic]);
        cli_execute("preadventure.ash");
        set_auto_attack(0);
        adv1($location[cobb's knob treasury]);
        set_property("subscript","");
        clearOverrides();
    }
    if (have_item($item[cosmic bowling ball]) && dayType() == 1 && get_property("script") == "FreeKill" && nextTrainStation() != "meat_mine"
        && !($strings[stompingBoots,peridot,godLobster] contains get_property("subscript"))
        && have_effect($effect[Lucky!]) == 0 && get_property("archSkeleton") != "true"
        && my_inebriety() <= inebriety_limit() && !choice_follows_fight() && !handling_choice() && get_property("noncombatForcerActive").to_boolean() == false){
        string[string] savedOverrides;
        foreach pref in $strings[unconditionalOverride,maxOverride,famOverride,hatOverride,mainOverride,weaponOverride,offOverride,backOverride,shirtOverride,pantsOverride,acc1Override,acc2Override,acc3Override,famEquipOverride,bonusOverride,tuneMLOverrides,subscript]
            savedOverrides[pref] = get_property(pref);
        try {
            set_property("maxOverride","combat,-equip drunkula's wineglass");
            set_property("famOverride", "peace turkey");
            set_property("mainOverride",", equip june cleaver");
            set_property("acc1Override", ", equip spring shoes");
            set_property("bonusOverride", " ");
            set_auto_attack(0);
            set_location($location[Cobb's Knob Treasury]);
            if (!cli_execute("preadventure.ash") || my_familiar() != $familiar[peace turkey]
                || !have_equipped($item[spring shoes]) || item_amount($item[cosmic bowling ball]) == 0)
                abort("I don't think we're ready for that treasury - we didn't prep free run properly!");
            adv1($location[cobb's knob treasury]);

        } finally {
            foreach pref, value in savedOverrides
                set_property(pref,value);
        }
    }
}

void postAdv(){
    int timingStarted = now_to_int();
    try {
        postAdvCore();
    } finally {
        fartoTiming("post_core", timingStarted);
    }
}

// ─── SPEND ADVENTURE ─────────────────────────────────────────────────────────

void spendAdv(){
    set_property("inSpendAdv","true");
    if (dayType() == 0){
        if (delay() && get_property("seaAftercore") == "true"){
            delayPrep();
            if (get_property("questM16Temple") != "finished")
                findHiddenTemple();
            else if (get_property("questM10Azazel") != "finished")
                azazelUnicornQuest();
            else if ((get_property("questG09Muscle") != "finished" && my_class() == $class[seal clubber]) || get_property("questL05Goblin") == "started")
                outskirts();
            else
                adv1($location[cobb's knob treasury]);
            clearOverrides();
            if (have_equipped($item[legendary seal-clubbing club])){
                cli_execute("debug off");
                abort();
            }
        }
        boolean vintnerEmpty = item_amount($item[1950 Vampire Vintner wine]) == 0 && get_property("vintnerCharge").to_int() == 0;
        if (vintnerEmpty && have_effect($effect[fishy]) == 0 && my_class() == $class[accordion thief])
            use($item[fishy pipe]);
        if (vintnerEmpty && have_effect($effect[fishy]) > 0){
            if (have_effect($effect[stenchform]) == 0)
                use($item[phial of stench]);
            if (item_amount($item[pufferfish spine]) < 38)
                retrieve_item(38,$item[pufferfish spine]);
            if (item_amount($item[grody jug]) == 0)
                retrieve_item($item[grody jug]);
            if (item_amount($item[shard of double-ice]) == 0)
                retrieve_item($item[shard of double-ice]);
            set_property("famOverride","vampire vintner");
            set_property("maxOverride","moxie");
            set_property("shirtOverride"," ");
            cli_execute("unequip shirt");
            set_property("backOverride",", equip Elf Guard SCUBA tank");
            set_property("acc1Override",", equip black glass");
            set_property("acc2Override",", equip peridot");
            set_property("famEquipOverride", available_amount($item[das boot]) > 0 ? ", equip das boot" : ", equip little bitty bathysphere");
            if (numeric_modifier("monster level").to_int() != 10)
                tuneML(10);
            adventure($location[the caliginous abyss],1);
            clearOverrides();
        }
        string [location] batWings = {
            $location[The Bat Hole Entrance]:"batWingsBatHoleEntrance",
            $location[Guano Junction]:"batWingsGuanoJunction",
            $location[The Batrat and Ratbat Burrow]:"batWingsBatratBurrow"
        };
        foreach loc in batWings{
            if (get_property(batWings[loc]) == "false"){
                set_property("backOverride",", equip bat wings");
                adv1(loc);
            }
            set_property("backOverride","");
        }
        forceNoncombats();
    }
    if (my_familiar() == $familiar[comma chameleon] && chameleon() != $familiar[Robortender]){
        set_property("commaFamiliar","");
    }
    if (dayType() == 1 && get_property("commaFamiliar") != "Robortender"){
        if (get_property("_pocketProfessorLectures").to_int() == 0 && locketAvailable() > 0 && have_effect($effect[everything looks purple]) == 0){
            string profTarget;
            profTarget = lowDrop().to_string();
            set_property("unconditionalOverride","familiar weight, equip roman candelabra, equip Mr. Cheeng's spectacles");
            altFam($familiar[Pocket Professor]);
            cli_execute("postadventure.ash");
            cli_execute("reminisce " + profTarget);
            while (get_property("_chainedRelativityMonster").to_monster() == profTarget.to_monster())
                run_combat();
            set_property("unconditionalOverride","");
            altFam($familiar[robortender]);
        }
    }
    if (dayType() == 1 && delay() && get_property("seaAftercore") == "true"){
        delayPrep();
        set_property("maxOverride","item drop");
        adv1($location[cobb's knob treasury]);
        clearOverrides();
    }
    if (free_Kill()){
        if (get_property("script") == "6-kiss" || get_property("script") == "TTT" || get_property("script") == "slime")
            return;
        clearOverrides();
        ELKPrep();

        if (to_int(get_property("blackForestProgress")) < 5 && numeric_modifier("combat rate") > -15)
            blackForest();
        else if ((get_property("questG09Muscle") != "finished" && my_class() == $class[seal clubber]) || get_property("questL05Goblin") == "started")
            outskirts();
        else if (get_property("questM16Temple") != "finished")
            findHiddenTemple();
        else if (get_property("questM10Azazel") != "finished")
            azazelUnicornQuest();
        else if (dayType() == 1 && get_property("shrunkenHeadZombieMonster") == ""){
            shrunkenDoughbat();
        } else if (!pearlsDone() && dayType() == 1){
            foreach str in $strings[anemone,bar,reef,deepests,trench]{
                if (get_property(pearls[str].donePref) == "false"){
                    set_property("famOverride","sword of s words");
                    set_property("maxOverride",pearls[str].ele_res + ", sea");
                    set_property("bonusOverride", " ");
                    adv1(pearls[str].loc);
                    set_property("maxOverride","");
                    set_property("bonusOverride", "");
                    break;
                }
            }
        } else if (dayType() == 1){
            set_property("maxOverride","item drop,sea,-tie");
            set_property("famOverride","sword of s words");
            adv1($location[the marinara trench]);
            set_property("famOverride","");
        } else if (can_adventure($location[cobb's knob treasury])) {
            set_property("maxOverride","item drop");
            set_property("famOverride","sword of s words");
            adv1($location[cobb's knob treasury]);
            set_property("famOverride","");
        }
        set_property("shirtOverride","");
        set_property("acc1Override","");
    }
    if (get_property("questL05Goblin") != "started" && to_int(get_property("blackForestProgress")) >= 5 && item_amount($item[observational glasses]) > 0 && have_effect($effect[Patent Aggression]) > 0)
        cli_execute("uneffect Patent Aggression");
    if (have_effect($effect[everything looks beige]) == 0 && (my_adventures() > 50 || dayType() == 1) && have_item($item[crepe paper parachute cape]))
        chargeFams();

    location CBBLoc = to_location(get_property("_cookbookbatQuestLastLocation"));
    if (!contains_text(get_property("_perilLocations"), to_string(to_int(CBBLoc))) && CBBLoc!= $location[the primordial soup]
        && get_property("_cookbookbatQuestIngredient") == "Yeast of Boris"
        && have_effect($effect[everything looks beige]) > 30 && my_adventures() > 50){
        cookbookbat();
    }
    if (free_run() && my_inebriety() <= inebriety_limit() && dayType() == 1){
        if (have_effect($effect[citizen of a zone]) == 0 && numeric_modifier("familiar weight") < 100){
            set_property("subscript","citizen");
            set_property("unconditionalOverride","monster level, equip little bitty bathysphere, equip spring shoes");
            set_property("famOverride", "patriotic eagle");
            adv1($location[The Defiled Cranny]);
            set_property("unconditionalOverride","");
            set_property("subscript","");
        } else if (nextTrainStation() != "meat_mine"){
            set_property("maxOverride","combat,-equip drunkula's wineglass");
            set_property("famOverride", "peace turkey");
            set_property("mainOverride",", equip june cleaver");
            set_property("offOverride",", 1000 bonus kramco");
            set_property("acc1Override", ", equip spring shoes");
            set_property("acc2Override",",equip Ass-Stompers of Violence");
            adv1($location[cobb's knob treasury]);
        }
        clearOverrides();
    }
    if (my_adventures() < 60 && to_int(get_property("_bookOfFactsWishes")) < 3)
        BoFaWish();
    if (dayType() == 0 &&  my_adventures() < 5){
        banishFish();
        set_property("famOverride","");
    }
    level11Sprint();
}

// ─── ENTRY ───────────────────────────────────────────────────────────────────

void main(){
    string boof = get_property("betweenBattleScript");
    try {
        postAdv();
        // This is to prevent an infinite postadventure loop
        if (my_adventures() != 0 && get_property("inSpendAdv") != "true"
            && get_property("subscript") != "godLobster"
            && !($strings[6-kiss,coat,stick,slime] contains get_property("script"))){
            try{
                spendAdv();
            } finally { 
                set_property("inSpendAdv","false");
            }
        }
    } finally {
        set_property("betweenBattleScript",boof);
        set_property("afterAdventureScript","postadventure.ash");
    }
}
