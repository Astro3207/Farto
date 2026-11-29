import iotm.ash;
import preadventure.ash;
import zlib.ash; // for sell_val() -- item valuation for itemDropValueAt()

// ─── farto.ash ───────────────────────────────────────────────────────────────
// ─── drop-value weighting (garbo's modeValueOfMeat/modeValueOfItem) ─────────

float baseMeatAt(location loc){
    float average;
    foreach mon, rate in appearance_rates(loc){
        if (rate > 0)
            average += rate/100 * meat_drop(mon);
    }
    return average + 25;
}

float itemDropValueAt(location loc){
    float total;
    foreach mon, rate in appearance_rates(loc){
        if (rate <= 0 || mon == $monster[none])
            continue;
        foreach idx, rec in item_drops_array(mon){
            if (rec.type != "n" && rec.type != "")
                continue;
            float worth = sell_val(rec.drop);
            if (worth <= 0)
                continue;
            total += (rate / 100.0) * (rec.rate / 100.0) * worth;
        }
    }
    return total / 100.0; // per-adventure expected value -> value of 1% Item Drop
}

// itemCap > 0 stops the maximizer valuing Item Drop past that % (e.g. once the
// drops that matter are guaranteed), so the slots go to Meat Drop instead.
void setDropWeighting(location loc, int itemCap){
    string mod = loc.environment == "underwater" ? ",sea, -tie" : "";
    string cap = itemCap > 0 ? " " + itemCap + " max" : "";
    set_property("maxOverride", to_string(baseMeatAt(loc) / 100.0) + " Meat Drop," + to_string(itemDropValueAt(loc)) + " Item Drop" + cap + mod);
}

void setDropWeighting(location loc){
    setDropWeighting(loc, 0);
}

// ─── shared zone helpers ─────────────────────────────────────────────────────

void dartHolster(){
    set_property("acc1Override", everfullReady() ? "" : ", equip everfull dart holster");
}

void returnPantsgiving(){
    int count = get_property("_pantsgivingCount").to_int();
    if (available_amount($item[pantsgiving]) > 0 && count >= (dayType() == 0 ? 50 : 500))
        stashreturn($item[pantsgiving]);
}

void advWithBanish(location loc, boolean needBanish){
    item banItem = needBanish ? banishGear(loc) : $item[none];
    if (banItem != $item[none])
        equip(banItem);
    adv1(loc, 0, "");
    if (banItem != $item[none])
        set_property(to_string(to_slot(banItem)) + "Override", "");
}

// ─── zones ───────────────────────────────────────────────────────────────────

void dayOneUnlocks(){
    cli_execute("postadventure");
    if (get_property("questM16Temple") != "finished")
        findHiddenTemple();
    else if (get_property("questM10Azazel") != "finished" && have_effect($effect[Patent Aggression]) == 0)
        azazelUnicornQuest();
    else if (available_amount($item[observational glasses]) == 0)
        azazelUnicornQuest();
    else if (to_int(get_property("blackForestProgress")) < 5)
        blackForest();
    else if ((get_property("questG09Muscle") != "finished" && my_class() == $class[seal clubber]) || get_property("questL05Goblin") == "started")
        outskirts();
    if (get_property("questL05Goblin") != "started" && available_amount($item[mayfly bait necklace]) > 0){
        if (get_property("questL05Goblin") == "step1"){
            set_property("hatOverride",", equip Knob Goblin harem veil");
            set_property("pantsOverride",", equip Knob Goblin harem pants");
            if (!outfit("Knob Goblin Harem Girl Disguise"))
                abort("I'm not dressed provocatively enough!");
            if (have_effect($effect[Knob Goblin Perfume]) == 0)
                use($item[Knob Goblin perfume]);
            adv1($location[Throne Room]);
            set_property("hatOverride","");
            set_property("pantsOverride","");
        }
        if (item_amount($item[Cobb's Knob Menagerie key]) == 0){
            set_property("acc1Override",", equip peridot of peril");
            adv1($location[Cobb's Knob Laboratory]);
            set_property("acc1Override","");
        }
        abort("Hunter use heartstone banish and monkeypaw slap and do the mayfly manually, send it to me and Ill script it in fully");
    }
}

void bladdering(){
    set_property("subscript","bladdering");
    if (available_amount($item[pantsgiving]) == 0)
        stashgrab($item[pantsgiving]);
    set_property("bonusOverride"," ");
    set_property("maxOverride","combat,-equip drunkula's wineglass");
    set_property("famOverride", "peace turkey");
    if (get_property("_seadentWaveZone") == "Cobb's Knob Treasury" && have_effect($effect[fishy]) <= 1)
        set_property("mainOverride",", equip monodent of the sea");
    else if (!contains_text(get_property("legendaryAcornsPlanted"),"SEA_FRUIT"))
        set_property("mainOverride",", equip legendary acorndion");   // Cadenza in the flooded Treasury plants a sea fruit acorn
    else
        set_property("mainOverride",", equip june cleaver");
    if (get_property("_pantsgivingCount") < 500)
        stashgrab($item[pantsgiving]);
    // Sweatpants first until all 3 Sweat Out Some Booze casts are spent, then pantsgiving.
    if (available_amount($item[designer sweatpants]) > 0 && get_property("_sweatOutSomeBoozeUsed").to_int() < 3 && my_inebriety() > 1)
        set_property("pantsOverride",", equip designer sweatpants");
    else if (available_amount($item[pantsgiving]) > 0 && get_property("_pantsgivingCount").to_int() < 500)
        set_property("pantsOverride",", equip pantsgiving");
    else
        set_property("pantsOverride",", equip designer sweatpants");
    set_property("acc1Override",", equip spring shoes");
    if (have_item($item[mime army infiltration glove]) && my_primestat() != $stat[moxie])
        set_property("acc2Override", ", equip mime army infiltration glove");
    set_property("acc3Override",", equip mafia thumb ring");
    set_property("offOverride",", 1000 bonus carnivorous potted plant");
    if (get_property("_hoboUnderlingSummons").to_int() < 5){
        set_property("acc1Override",", equip Hodgman's bow tie");
        set_property("pantsOverride",", equip Hodgman's lobsterskin pants");
        set_property("hatOverride",", equip Hodgman's porkpie hat");
    } else
        set_property("hatOverride","");
    set_property("famEquipOverride",", equip tiny rake");
    if (have_effect($effect[Apriling Band Battle Cadence]) == 0 && total_turns_played() >= get_property("nextAprilBandTurn").to_int())
        cli_execute("aprilband effect c");
    adv1($location[cobb's knob treasury]);
    if (my_adventures() <= 1 && get_property("_pantsgivingCount").to_int() <= 450 && get_property("_twelveNightEnergyUsed") == "false" && mall_price($item[Twelve Night Energy]) < 200000)
        use($item[twelve night energy]);
}

void inko(){
    setDropWeighting($location[The Marinara Trench], 433);
    if (have_effect($effect[everything looks red]) == 0 && bullseyeReady() >= 2)
        set_property("famOverride","sword of s words");
    else if (!have_familiar($familiar[robortender]))
        altFam($familiar[robortender]);
    else
        set_property("famOverride","");
    dartHolster();
    returnPantsgiving();
    if (get_property("_floundryItemCreated") == "false"){
        whitelist("Bonus Adventures from Hell");
        retrieve_item($item[carpe]);
        whitelist("homeclan");
    }
    string banishedList = get_property("banishedMonsters");
    boolean needBanish = false;
    boolean monodent = false;
    if (!contains_text(banishedList,"fisherfish") || !contains_text(banishedList,"diving belle")){
        if (!contains_text(get_property("legendaryAcornsPlanted"),"The Marinara Trench:SEA_FRUIT"))
            set_property("mainOverride", ", equip legendary acorndion");
        needBanish = true;
    } else if (!contains_text(banishedList,"Mer-kin diver")){
        if (have_effect($effect[fishy]) < my_adventures() && my_class() == $class[seal clubber]){
            set_property("mainOverride",", equip monodent of the sea");
            monodent = true;
        } else {
            set_property("mainOverride","");
            needBanish = true;
        }
    } else if (!contains_text(get_property("legendaryAcornsPlanted"),"The Marinara Trench:SEA_FRUIT,BETTER_DIVER"))
        set_property("mainOverride", ", equip legendary acorndion");
    advWithBanish($location[The Marinara Trench], needBanish);
    //sometimes sweat out some booze get's cast later in the day
    if (my_adventures() < 10 && my_inebriety() < inebriety_limit())
        cli_execute("CONSUME ALL");
    if (monodent)
        set_property("mainOverride","");
}

void cowo(){
    setDropWeighting($location[the coral corral]);
    set_property("famOverride","");
    dartHolster();
    returnPantsgiving();
    advWithBanish($location[The Coral Corral],
        !contains_text(get_property("banishedMonsters"),"Mer-kin rustler")
        || !contains_text(get_property("banishedMonsters"),"sea cowboy"));
}

void garbo(){
    setDropWeighting($location[barf mountain]);
    set_property("famOverride", have_effect($effect[Citizen of a Zone]) == 0 ? "patriotic eagle" : "");
    set_property("backOverride","");
    string tracked = get_property("trackedMonsters");
    int knuckles = to_int(get_property("_knuckleboneDrops"));
    boolean slashGarbage = !contains_text(tracked, "garbage tourist:McHugeLarge Slash") && knuckles == 100;
    boolean slashAngry   = !contains_text(tracked, "angry tourist:McHugeLarge Slash") && knuckles < 100;
    set_property("offOverride", slashGarbage || slashAngry ? ", 1000 bonus McHugeLarge left pole" : "");
    set_property("acc3Override", slashGarbage ? ", equip peridot of peril" : "");
    dartHolster();
    returnPantsgiving();
    adv1($location[barf mountain],0,"");
}

// ─── called from postadventure ───────────────────────────────────────────────

void shadowRealmNCForce(){
    if (get_property("script") == "stick" || get_property("script") == "coat")
        return;
    if (get_property("_shadowAffinityToday") == "false" || have_effect($effect[shadow affinity]) > 0){
        if (get_property("questRufus")== "unstarted"){
            use($item[closed-circuit pay phone]);
        }
        while (have_effect($effect[shadow affinity]) > 0){
            shadowRealm();
        }
    }
    if (have_effect($effect[null afternoon]) == 0)
        use($item[null-day exploit]);
    string bbs = get_property("betweenBattleScript");
    while (get_property("noncombatForcerActive") == "true"){
        set_property("acc2Override",", equip petrified wood wizard's pouch");
        use($item[closed-circuit pay phone]);
        if (get_property("_mcHugeLargeAvalancheUses").to_int() < 3)
            set_property("acc3Override",", equip McHugeLarge left ski");
        if (get_property("_spikolodonSpikeUses").to_int() < 5){
            set_property("shirtOverride",", equip parka spikolodon");
        }
        if (get_property("rufusQuestTarget") == "shadow scythe")
            use_skill($skill[Cannelloni Cocoon]);
        if (get_property("rufusQuestTarget") == "shadow orrery"){
            set_property("betweenBattleScript","");
            cli_execute("maximize elemental damage");
        }
        adv1($location[Shadow Rift (The Nearby Plains)],0,"");
        use($item[closed-circuit pay phone]);
        if (item_amount($item[Rufus's shadow lodestone]) > 0)
            adv1($location[Shadow Rift (The Nearby Plains)],0,"");
    }
    set_property("betweenBattleScript", bbs);
    set_property("shirtOverride","");
    set_property("acc2Override","");
    set_property("acc3Override","");
    set_property("maxOverride","");
}

// ─── ENTRY ───────────────────────────────────────────────────────────────────

void main(){
    try {
        starter();
        if (dayType() == 0 && get_property("currentBedding") != "forest canopy bed" && isFartScauce()){
            retrieve_item($item[forest canopy bed]);
            visit_url("inv_use.php?whichitem="+$item[forest canopy bed].id+"&pwd&confirm=true&which=3");
            set_property("currentBedding","forest canopy bed");
        } else if (dayType() == 1 && get_property("currentBedding") != "saltwaterbed"){
            retrieve_item($item[saltwaterbed]);
            visit_url("inv_use.php?whichitem="+$item[saltwaterbed].id+"&pwd&confirm=true&which=3");
            set_property("currentBedding","saltwaterbed");
        }
        if (to_int(get_property("_pantsgivingCount")) < 50 && available_amount($item[pantsgiving]) == 0)
            stashgrab($item[pantsgiving]);
        set_property("script","farto");
        while (my_adventures() > 0){
            if (numeric_modifier("sleaze damage") + numeric_modifier("sleaze spell damage") > 1600)
                unlock_zeppelin();
            if (dayType() == 0 && (get_property("questM16Temple") != "finished" || get_property("questM10Azazel") != "finished" || to_int(get_property("blackForestProgress")) < 5 || get_property("questL05Goblin") == "started")){
                dayOneUnlocks();
            } else if (dayType() == 0 && get_property("bladderMax").to_boolean() == true){
                if (my_class() == $class[seal clubber] && have_effect($effect[shamed]) > my_adventures())
                    visit_url("account.php?am=1&pwd="+my_hash()+"&action=flag_disablefacts&value=1&ajax=1");
                bladdering();
            } else if ((my_class() == $class[accordion thief] || have_effect($effect[fishy]) > 0) || dayType() == 0){
                if (dayType() == 0){
                    ptrackOnce("InkoD1");
                    if (my_class() == $class[seal clubber] && have_effect($effect[imagining guts]) > my_adventures())
                        visit_url("account.php?am=1&pwd="+my_hash()+"&action=flag_disablefacts&value=1&ajax=1");
                }
                inko();
            } else if (my_class() == $class[pastamancer] && numeric_modifier($modifier[meat drop]) > 1700){
                cowo();
            }else{
                if (get_property("_stenchAirportToday") == "false")
                    use($item[one-day ticket to Dinseylandfill]);
                garbo();
            }
        }
        if (my_adventures() == 0 && dayType() == 1)
            ptrackOnce("InkoD2End");
    } finally {
        visit_url("account.php?am=1&pwd="+my_hash()+"&action=flag_disablefacts&value=0&ajax=1");
        finisher();
    }
}
