import iotm.ash;

// ─── ESP mission (choice 989) ───────────────────────────────────────────────
// Option number for the clue phrase on the page; 0 when none matches.
string[int] espClues = {
    1: "ever-changing constellation",
    2: "circle of light",
    3: "waves a fly",
    4: "back to square one",
    5: "adds to your anxiety"
};

int ESPmission(string page){
    int num;
    foreach option, clue in espClues
        if (contains_text(page, clue))
            num = option;
    return num;
}


string [int, int] puzzleOutcomes;

// Rebuilds the global outcomes map from "step,choice:outcome|..." in the pref.
void puzzleBoxOutcomes() {
    clear(puzzleOutcomes);
    string pref = get_property("intriguingPuzzleBoxOutcomes");
    if (pref == "")
        return;
    foreach i, entry in split_string(pref, "\\|") {
        string [int] kv = split_string(entry, ":");
        if (count(kv) < 2)
            continue;
        string [int] key = split_string(kv[0], ",");
        if (count(key) < 2)
            continue;
        puzzleOutcomes[key[0].to_int(), key[1].to_int()] = kv[1];
    }
}


// ─── Pill keeper (choice 536) ───────────────────────────────────────────────
// Walks the choice chain toward whichever pill we have fewer of; retries on
// server errors.
void distentionPills(){
    int target = available_amount($item[distention pill]) < available_amount($item[synthetic dog hair pill]) ? 1 : 2;
    int tries = 0, maxTries = 5;
    repeat {
        if (available_choice_options()[1] == "Down the Hatch!")
            run_choice(1);
        if (available_choice_options()[1] == "Have a Drink")
            run_choice(1);
        if (available_choice_options()[2] == "Try That One Door")
            run_choice(2);
        if (available_choice_options()[1] == "Follow Captain Smirk")
            run_choice(target);
        //if still in choice, give it a few seconds before trying again
        if (handling_choice()) {
            print("problem encountered while handling the choice","blue");
            if (++tries < maxTries) {
                print("waiting a few seconds to try again","blue");
                wait(5);
            }
            else {
                print(`giving up after {tries} tries`,"red");
            }
        }
    } until (!handling_choice());
}

// ─── Darts perk priority (choice 1525) ──────────────────────────────────────
// Ported from garbo-choice DART_PERKS: lower index = more preferred. An option
// not in the list is never taken unless it's the only kind offered.
string[int] dartPerks = {
    "Bullseyes do not impress you much",
    "You are less impressed by bullseyes",
    "25% better chance to hit bullseyes",
    "25% More Accurate bullseye targeting",
    "25% Better bullseye targeting",
    "Extra stats from stats targets",
    "Expand your dart capacity by 1",
    "Throw a second dart quickly",
    "Butt awareness",
    "Increase Dart Deleveling from deleveling targets",
    "Add Hot Damage",
    "Add Cold Damage",
    "Add Sleaze Damage",
    "Add Spooky Damage",
    "Add Stench Damage",
    "Deal 25-50% more damage",
    "Deal 25-50% extra damage",
    "Deal 25-50% greater damage"
};

int bestDartsOption(){
    string[int] opts = available_choice_options();
    int bestNum;
    int bestRank = 999;
    boolean seen;
    foreach num, text in opts{
        int rank = 999;
        foreach i, perk in dartPerks
            if (contains_text(text, perk)){
                rank = i;
                break;
            }
        if (!seen || rank < bestRank){
            seen = true;
            bestRank = rank;
            bestNum = num;
        }
    }
    return bestNum;
}

// ─── Voting booth (choice 1331) ─────────────────────────────────────────────
// Ported from garbo-choice voterSetup: pick the better of _voteMonster1/2 for
// the g= field, and the highest-priority _voteLocal1..4 for both local[] picks.
// garbo's exact meat projection isn't reproducible here, so the initiative
// weights are hand values; Adventures uses valueOfAdventure.
float[string] voteInitPriority = {
    "Meat Drop: +30":               100.0,
    "Item Drop: +15":               30.0,
    "Adventures: +1":               get_property("valueOfAdventure").to_float(),
    "Familiar Experience: +2":      8.0,
    "Monster Level: +10":           5.0,
    "Muscle Percent: +25":          3.0,
    "Mysticality Percent: +25":     3.0,
    "Moxie Percent: +25":           3.0,
    "Experience (Muscle): +4":      2.0,
    "Experience (Mysticality): +4": 2.0,
    "Experience (Moxie): +4":       2.0,
    "Meat Drop: -30":               -2.0,
    "Item Drop: -15":               -2.0,
    "Familiar Experience: -2":      -2.0
};

float voteMonsterValue(monster m){
    switch (m){
    case $monster[terrible mutant]:      return item_value($item[glob of undifferentiated tissue]) + 10;
    case $monster[angry ghost]:          return item_value($item[ghostly ectoplasm]) * 1.11;
    case $monster[government bureaucrat]: return item_value($item[absentee voter ballot]) * 0.05 + 68.75;
    case $monster[annoyed snake]:        return to_float(gameday_to_int());
    case $monster[slime blob]:           return 95.0 - gameday_to_int();
    }
    return 0;
}

int voteMonsterPick(){
    return voteMonsterValue(to_monster(get_property("_voteMonster1")))
        >= voteMonsterValue(to_monster(get_property("_voteMonster2"))) ? 1 : 2;
}

// The booth keeps TWO of the four offered initiatives. Return the 0-indexed
// positions of the best two _voteLocal1..4, highest first.
int[int] voteLocalPicks(){
    float[int] val;
    for i from 1 to 4{
        string loc = get_property("_voteLocal" + i);
        val[i - 1] = voteInitPriority contains loc
            ? voteInitPriority[loc]
            : (contains_text(loc, "-") ? -1.0 : 1.0);
    }
    int first, second;
    boolean haveFirst, haveSecond;
    foreach idx, v in val{
        if (!haveFirst || v > val[first]){
            second = first; haveSecond = haveFirst;
            first = idx;    haveFirst = true;
        } else if (!haveSecond || v > val[second]){
            second = idx;   haveSecond = true;
        }
    }
    int[int] out;
    out[0] = first;
    out[1] = second;
    return out;
}

void main(int whichchoice, string page) {
    switch (whichchoice){
        // ── simple: a single fixed run_choice(#), grouped by that number, then by case # ──
        case 633:
        case 705:
        case 806:
        case 1344:
        case 1471:
        case 1472:
        case 1475:
        case 1566:
            run_choice(1);
            break;

        case 118:
        case 567:
        case 857:
        case 866:
        case 1202:
            run_choice(2);
            break;

        case 690:
        case 691:
        case 693:
        case 793:
        case 920:
        case 1208:
        case 1467:
        case 1469:
        case 1693:
            run_choice(3);
            break;

        case 1387:
            run_choice(3);
            cli_execute("relogin");
            break;

        case 584:
        case 1064:
            run_choice(4);
            break;

        case 1312:
        case 1599:
            run_choice(5);
            break;

        case 523:
        case 781:
        case 783:
        case 791:
        case 1090:
        case 1119:
        case 1237:
        case 1250:
            run_choice(6);
            break;

        case 692:
            run_choice(8);
            break;

        // ── complex: conditional / multiple / dynamic run_choice, or none at all -- sorted by case # ──
        case 211:
        case 1310:
            run_choice(1);
            run_choice(3);
            break;
        case 787:
            run_choice(1);
            run_choice(6);
            break;
        case 218:
            if (get_property("choiceAdventure218") == "0"){
                buffer heapQueue = to_buffer(get_property("heapQueue"));
                append(heapQueue, ", " + last_choice());
                delete(heapQueue,0,5);
                set_property("heapQueue",to_string(heapQueue));
            }
            if (get_property("script") == "junko")
                user_confirm("Heap manually");
            break;
        // Slime Tube uvula/gall-bladder choice. <clanId>Tickled state (set by
        // slime.ash / advanced by unlockerCCS): "done"/"ML" -> skip (option 2);
        // fresh ("" / "started") + a caustic slime nodule -> tickle (option 1),
        // stamp "tickled". Tickling is once per instance.
        case 337: {
            string tickled = get_property(get_clan_id() + "Tickled");
            if (item_amount($item[caustic slime nodule]) > 0 && !($strings[done, ML, finished, tickled] contains tickled)){
                run_choice(1);
                set_property(get_clan_id() + "Tickled", "tickled");
            } else
                run_choice(2);
            break;
        }
        case 360:
            if (item_amount($item[memory of a glowing crystal]) == 0){
                run_choice(1);
                cli_execute("porkfuture");
            } else {
                run_choice(2);
            }
            break;
        case 399:
        case 400:
        case 401:
            buffer elementaryQueue = to_buffer(get_property("elementaryQueue"));
            append(elementaryQueue, ", " + last_choice());
            delete(elementaryQueue,0,5);
            set_property("elementaryQueue",to_string(elementaryQueue));
            run_choice(1);
            break;
        case 443:
            cli_execute("chess solve");
            break;
        case 451:
            if (item_amount($item[plus sign]) == 0){
                run_choice(3);
            } else {
                run_choice(5);
            }
            break;
        case 525:
run_choice(3); // turn 0: say8
run_choice(4); // turn 1: beep
run_choice(5); // turn 2: say2
run_choice(3); // turn 3: say15
run_choice(5); // turn 4: say5
run_choice(1); // turn 5: say10
run_choice(5); // turn 6: beep
run_choice(1); // turn 7: say18
run_choice(5); // turn 8: beep
run_choice(3); // turn 9: say17
run_choice(3); // turn 10: say5
run_choice(1); // turn 11: say8
run_choice(1); // turn 12: say6
run_choice(6); // turn 13: say6
run_choice(4); // turn 14: say11
run_choice(4); // turn 15: say8
run_choice(1); // turn 16: say7
run_choice(5); // turn 17: say8
run_choice(3); // turn 18: say12
run_choice(1); // turn 19: click
run_choice(1); // turn 20: click
run_choice(3); // turn 21: beep
run_choice(2); // turn 22: beep
run_choice(1); // turn 23: say1
run_choice(5); // turn 24: say1
run_choice(1); // turn 25: say10
run_choice(2); // turn 26: beep
run_choice(1); // turn 27: say7
run_choice(1); // turn 28: click
run_choice(1); // turn 29: beep
run_choice(5); // turn 30: say1
run_choice(1); // turn 31: say4
run_choice(2); // turn 32: beep
run_choice(4); // turn 33: say15
run_choice(6); // turn 34: say9
run_choice(6); // turn 35: say13
run_choice(6); // turn 36: say15
run_choice(2); // turn 37: click
run_choice(1); // turn 38: click
run_choice(2); // turn 39: click
run_choice(1); // turn 40: say15
run_choice(4); // turn 41: say5
run_choice(4); // turn 42: beep
run_choice(1); // turn 43: say14
run_choice(2); // turn 44: say6
run_choice(4); // turn 45: say4
run_choice(2); // turn 46: say7
run_choice(2); // turn 47: beep
run_choice(3); // turn 48: beep
run_choice(1); // turn 49: say13
run_choice(3); // turn 50: say4
run_choice(3); // turn 51: say2
run_choice(4); // turn 52: beep
run_choice(6); // turn 53: say5
run_choice(4); // turn 54: say15
run_choice(4); // turn 55: say16
run_choice(4); // turn 56: say12
run_choice(5); // turn 57: say3
run_choice(6); // turn 58: say2
run_choice(1); // turn 59: click
run_choice(1); // turn 60: say4
run_choice(2); // turn 61: beep
run_choice(2); // turn 62: say8
run_choice(1); // turn 63: say2
run_choice(5); // turn 64: say18
run_choice(2); // turn 65: beep
run_choice(3); // turn 66: say5
run_choice(1); // turn 67: click
run_choice(4); // turn 68: say7
run_choice(5); // turn 69: beep
run_choice(5); // turn 70: beep
run_choice(5); // turn 71: say5
run_choice(5); // turn 72: say1
run_choice(1); // turn 73: beep
run_choice(1); // turn 74: click
run_choice(1); // turn 75: beep
run_choice(1); // turn 76: say9
run_choice(1); // turn 77: say7
run_choice(1); // turn 78: say4
run_choice(5); // turn 79: beep
run_choice(5); // turn 80: say9
run_choice(1); // turn 81: say11
run_choice(1); // turn 82: say13
run_choice(1); // turn 83: click
run_choice(4); // turn 84: say16
run_choice(3); // turn 85: click
run_choice(1); // turn 86: say7
run_choice(2); // turn 87: say13
run_choice(2); // turn 88: say18
run_choice(2); // turn 89: beep
run_choice(6); // turn 90: say14
run_choice(1); // turn 91: say1
run_choice(4); // turn 92: say6
run_choice(1); // turn 93: click
run_choice(2); // turn 94: beep
run_choice(1); // turn 95: click
run_choice(5); // turn 96: beep
run_choice(1); // turn 97: say2
run_choice(2); // turn 98: say16
run_choice(4); // turn 99: say8
run_choice(4); // turn 100: say1
run_choice(1); // turn 101: say8
run_choice(1); // turn 102: beep
run_choice(2); // turn 103: say17
run_choice(1); // turn 104: click
run_choice(1); // turn 105: say12
run_choice(3); // turn 106: say14
run_choice(3); // turn 107: say18
run_choice(1); // turn 108: say15
run_choice(1); // turn 109: say11
run_choice(2); // turn 110: say16
run_choice(1); // turn 111: say14
run_choice(3); // turn 112: say10
run_choice(4); // turn 113: say6
run_choice(2); // turn 114: say9
run_choice(1); // turn 115: say5
run_choice(5); // turn 116: beep
run_choice(5); // turn 117: say5
run_choice(1); // turn 118: click
run_choice(5); // turn 119: say15
run_choice(5); // turn 120: say13
run_choice(1); // turn 121: say7
run_choice(6); // turn 122: beep
run_choice(1); // turn 123: say5
run_choice(3); // turn 124: say8
run_choice(6); // turn 125: say7
run_choice(3); // turn 126: click
run_choice(1); // turn 127: say14
run_choice(1); // turn 128: beep
run_choice(3); // turn 129: say11
run_choice(2); // turn 130: beep
run_choice(1); // turn 131: say15
run_choice(4); // turn 132: beep
run_choice(3); // turn 133: say17
run_choice(1); // turn 134: say4
run_choice(5); // turn 135: beep
run_choice(2); // turn 136: say10
run_choice(2); // turn 137: say18
run_choice(2); // turn 138: say4
run_choice(6); // turn 139: beep
run_choice(1); // turn 140: say13
run_choice(3); // turn 141: say17
run_choice(4); // turn 142: beep
run_choice(3); // turn 143: say16
run_choice(1); // turn 144: say14
run_choice(1); // turn 145: click
run_choice(2); // turn 146: say18
run_choice(2); // turn 147: say2
run_choice(2); // turn 148: say4
run_choice(3); // turn 149: say16
run_choice(2); // turn 150: say8
run_choice(2); // turn 151: say7
run_choice(1); // turn 152: click
run_choice(2); // turn 153: say5
run_choice(3); // turn 154: say9
run_choice(2); // turn 155: say2
run_choice(4); // turn 156: say1
run_choice(4); // turn 157: say10
run_choice(2); // turn 158: say16
run_choice(6); // turn 159: say16
run_choice(1); // turn 160: say8
run_choice(6); // turn 161: say6
run_choice(3); // turn 162: say4
run_choice(1); // turn 163: click
run_choice(5); // turn 164: say6
run_choice(2); // turn 165: say9
run_choice(3); // turn 166: say17
run_choice(6); // turn 167: say4
run_choice(4); // turn 168: say5
run_choice(2); // turn 169: beep
run_choice(4); // turn 170: say12
run_choice(2); // turn 171: say13
run_choice(5); // turn 172: say4
run_choice(1); // turn 173: say10
run_choice(5); // turn 174: beep
run_choice(1); // turn 175: click
run_choice(5); // turn 176: say18
run_choice(2); // turn 177: say8
run_choice(2); // turn 178: say16
run_choice(5); // turn 179: say18
run_choice(2); // turn 180: beep
run_choice(2); // turn 181: beep
run_choice(3); // turn 182: say15
run_choice(3); // turn 183: beep
run_choice(3); // turn 184: say11
run_choice(2); // turn 185: beep
run_choice(1); // turn 186: say13
run_choice(2); // turn 187: say10
run_choice(1); // turn 188: say17
run_choice(6); // turn 189: beep
run_choice(6); // turn 190: say15
run_choice(1); // turn 191: say14
run_choice(3); // turn 192: say2
run_choice(2); // turn 193: say9
run_choice(4); // turn 194: say15
run_choice(5); // turn 195: say5
run_choice(3); // turn 196: say11
run_choice(1); // turn 197: click
run_choice(1); // turn 198: beep
run_choice(2); // turn 199: say6
run_choice(3); // turn 200: say5
run_choice(1); // turn 201: click
run_choice(2); // turn 202: say4
run_choice(6); // turn 203: say4
run_choice(3); // turn 204: say11
run_choice(3); // turn 205: say18
run_choice(4); // turn 206: beep
run_choice(1); // turn 207: say13
run_choice(1); // turn 208: click
run_choice(2); // turn 209: say16
run_choice(6); // turn 210: say3
run_choice(1); // turn 211: say14
run_choice(1); // turn 212: click
run_choice(1); // turn 213: beep
run_choice(1); // turn 214: beep
run_choice(1); // turn 215: beep
run_choice(4); // turn 216: say15
run_choice(3); // turn 217: say10
run_choice(1); // turn 218: beep
run_choice(3); // turn 219: say16
run_choice(1); // turn 220: say18
run_choice(1); // turn 221: say10
run_choice(1); // turn 222: say11
run_choice(2); // turn 223: say17
run_choice(1); // turn 224: say18
run_choice(2); // turn 225: beep
run_choice(1); // turn 226: beep
run_choice(4); // turn 227: beep
run_choice(4); // turn 228: say16
run_choice(5); // turn 229: say7
run_choice(1); // turn 230: click
run_choice(5); // turn 231: say17
run_choice(3); // turn 232: say1
run_choice(1); // turn 233: beep
run_choice(1); // turn 234: beep
run_choice(6); // turn 235: say9
run_choice(4); // turn 236: beep
run_choice(1); // turn 237: say7
run_choice(1); // turn 238: beep
run_choice(1); // turn 239: say16
run_choice(4); // turn 240: say12
run_choice(1); // turn 241: say18
run_choice(5); // turn 242: say17
run_choice(1); // turn 243: click
run_choice(1); // turn 244: beep
run_choice(5); // turn 245: beep
run_choice(3); // turn 246: beep
run_choice(5); // turn 247: say12
run_choice(3); // turn 248: say3
run_choice(1); // turn 249: say12
run_choice(6); // turn 250: say8
run_choice(3); // turn 251: click
run_choice(1); // turn 252: click
run_choice(1); // turn 253: say6
run_choice(3); // turn 254: say10
run_choice(2); // turn 255: say1
run_choice(6); // turn 256: say8
run_choice(1); // turn 257: beep
run_choice(1); // turn 258: beep
run_choice(1); // turn 259: say17
run_choice(1); // turn 260: beep
run_choice(6); // turn 261: say14
run_choice(4); // turn 262: say2
run_choice(2); // turn 263: say14
run_choice(2); // turn 264: click
run_choice(3); // turn 265: beep
run_choice(1); // turn 266: say13
run_choice(1); // turn 267: click
run_choice(3); // turn 268: say8
run_choice(2); // turn 269: beep
run_choice(4); // turn 270: beep
run_choice(2); // turn 271: click
run_choice(1); // turn 272: click
run_choice(3); // turn 273: say9
run_choice(3); // turn 274: say3
run_choice(1); // turn 275: say14
run_choice(1); // turn 276: click
run_choice(1); // turn 277: beep
run_choice(5); // turn 278: beep
run_choice(6); // turn 279: say9
run_choice(2); // turn 280: say2
run_choice(2); // turn 281: say11
run_choice(2); // turn 282: say12
run_choice(1); // turn 283: say16
run_choice(1); // turn 284: click
run_choice(4); // turn 285: beep
run_choice(6); // turn 286: beep
run_choice(3); // turn 287: say2
run_choice(6); // turn 288: say3
run_choice(2); // turn 289: beep
run_choice(5); // turn 290: say10
run_choice(2); // turn 291: say5
run_choice(5); // turn 292: say13
run_choice(3); // turn 293: say5
run_choice(6); // turn 294: say3
run_choice(4); // turn 295: beep
run_choice(2); // turn 296: say5
run_choice(4); // turn 297: beep
run_choice(5); // turn 298: say3
run_choice(4); // turn 299: say12
run_choice(3); // turn 300: say3
run_choice(6); // turn 301: say16
run_choice(3); // turn 302: say6
run_choice(6); // turn 303: beep
run_choice(4); // turn 304: say2
run_choice(1); // turn 305: beep
run_choice(2); // turn 306: say16
run_choice(1); // turn 307: say7
run_choice(2); // turn 308: say12
run_choice(3); // turn 309: beep
run_choice(6); // turn 310: say11
run_choice(1); // turn 311: say12
run_choice(4); // turn 312: beep
run_choice(1); // turn 313: beep
run_choice(5); // turn 314: say7
run_choice(5); // turn 315: beep
run_choice(2); // turn 316: say5
run_choice(1); // turn 317: click
run_choice(5); // turn 318: beep
run_choice(1); // turn 319: say14
run_choice(1); // turn 320: say8
run_choice(2); // turn 321: say9
run_choice(2); // turn 322: beep
run_choice(1); // turn 323: click
run_choice(2); // turn 324: say9
run_choice(5); // turn 325: say12
run_choice(1); // turn 326: say11
run_choice(2); // turn 327: say1
run_choice(1); // turn 328: say12
run_choice(3); // turn 329: say10
run_choice(2); // turn 330: say14
run_choice(2); // turn 331: say4
run_choice(2); // turn 332: say9
run_choice(2); // turn 333: beep
run_choice(6); // turn 334: say14
run_choice(1); // turn 335: beep
run_choice(4); // turn 336: say8
run_choice(6); // turn 337: beep
run_choice(1); // turn 338: say11
run_choice(1); // turn 339: say9
run_choice(1); // turn 340: say3
run_choice(4); // turn 341: say3
run_choice(2); // turn 342: say14
run_choice(3); // turn 343: say7
run_choice(1); // turn 344: say5
run_choice(2); // turn 345: say5
run_choice(1); // turn 346: say7
run_choice(3); // turn 347: say6
run_choice(1); // turn 348: beep
run_choice(1); // turn 349: say11
run_choice(3); // turn 350: click
run_choice(4); // turn 351: say4
run_choice(3); // turn 352: beep
run_choice(4); // turn 353: say6
run_choice(2); // turn 354: click
run_choice(1); // turn 355: say17
run_choice(2); // turn 356: say5
run_choice(2); // turn 357: beep
run_choice(6); // turn 358: beep
run_choice(5); // turn 359: say17
run_choice(6); // turn 360: say10
run_choice(1); // turn 361: click
run_choice(2); // turn 362: beep
run_choice(2); // turn 363: click
run_choice(3); // turn 364: say9
run_choice(1); // turn 365: say12
run_choice(3); // turn 366: click
run_choice(3); // turn 367: say8
run_choice(5); // turn 368: say6
run_choice(2); // turn 369: beep
run_choice(1); // turn 370: beep
run_choice(1); // turn 371: say18
run_choice(5); // turn 372: beep
run_choice(1); // turn 373: beep
run_choice(1); // turn 374: beep
run_choice(2); // turn 375: beep
run_choice(3); // turn 376: say10
run_choice(2); // turn 377: click
run_choice(2); // turn 378: say15
run_choice(4); // turn 379: say12
run_choice(3); // turn 380: beep
run_choice(2); // turn 381: beep
run_choice(2); // turn 382: say6
run_choice(1); // turn 383: say7
run_choice(1); // turn 384: say7
run_choice(1); // turn 385: click
run_choice(3); // turn 386: say9
run_choice(2); // turn 387: beep
run_choice(1); // turn 388: beep
run_choice(3); // turn 389: say7
run_choice(1); // turn 390: beep
run_choice(1); // turn 391: say18
run_choice(5); // turn 392: say17
run_choice(1); // turn 393: click
run_choice(5); // turn 394: say5
run_choice(1); // turn 395: say6
run_choice(1); // turn 396: click
run_choice(4); // turn 397: say1
run_choice(5); // turn 398: say1
run_choice(3); // turn 399: say10
run_choice(2); // turn 400: say13
run_choice(1); // turn 401: say4
run_choice(4); // turn 402: say15
run_choice(3); // turn 403: say6
run_choice(4); // turn 404: say11
run_choice(4); // turn 405: beep
run_choice(4); // turn 406: say10
run_choice(2); // turn 407: beep
run_choice(2); // turn 408: say3
run_choice(4); // turn 409: say3
run_choice(5); // turn 410: say16
run_choice(1); // turn 411: click
run_choice(3); // turn 412: beep
run_choice(3); // turn 413: say18
run_choice(2); // turn 414: say5
run_choice(4); // turn 415: say4
run_choice(5); // turn 416: say18
run_choice(2); // turn 417: say17
run_choice(1); // turn 418: click
run_choice(1); // turn 419: say15
run_choice(5); // turn 420: say7
run_choice(2); // turn 421: say5
run_choice(1); // turn 422: say4
run_choice(1); // turn 423: say5
run_choice(2); // turn 424: beep
run_choice(4); // turn 425: say6
run_choice(4); // turn 426: say6
run_choice(2); // turn 427: say18
run_choice(6); // turn 428: say4
run_choice(2); // turn 429: beep
run_choice(2); // turn 430: beep
run_choice(1); // turn 431: beep
run_choice(1); // turn 432: say5
run_choice(2); // turn 433: say3
run_choice(2); // turn 434: say15
run_choice(6); // turn 435: say15
run_choice(3); // turn 436: beep
run_choice(1); // turn 437: click
run_choice(5); // turn 438: say17
run_choice(3); // turn 439: say10
run_choice(4); // turn 440: beep
run_choice(2); // turn 441: beep
run_choice(6); // turn 442: say15
run_choice(6); // turn 443: say14
run_choice(3); // turn 444: say15
run_choice(1); // turn 445: click
run_choice(2); // turn 446: say17
run_choice(1); // turn 447: say6
run_choice(4); // turn 448: beep
run_choice(1); // turn 449: click
run_choice(5); // turn 450: say11
run_choice(3); // turn 451: say16
run_choice(2); // turn 452: say15
run_choice(1); // turn 453: say1
run_choice(5); // turn 454: say4
run_choice(5); // turn 455: beep
run_choice(1); // turn 456: click
run_choice(1); // turn 457: click
run_choice(1); // turn 458: beep
run_choice(1); // turn 459: beep
run_choice(6); // turn 460: say16
run_choice(2); // turn 461: say8
run_choice(3); // turn 462: say18
run_choice(4); // turn 463: beep
run_choice(3); // turn 464: beep
run_choice(5); // turn 465: say18
run_choice(2); // turn 466: say7
run_choice(1); // turn 467: say6
run_choice(2); // turn 468: say12
run_choice(3); // turn 469: say6
run_choice(2); // turn 470: say9
run_choice(1); // turn 471: say16
run_choice(1); // turn 472: click
run_choice(6); // turn 473: beep
run_choice(4); // turn 474: say1
run_choice(5); // turn 475: say17
run_choice(3); // turn 476: say6
run_choice(2); // turn 477: say9
run_choice(4); // turn 478: say11
run_choice(2); // turn 479: say10
run_choice(6); // turn 480: say13
run_choice(3); // turn 481: beep
run_choice(1); // turn 482: click
run_choice(1); // turn 483: beep
run_choice(4); // turn 484: say12
run_choice(4); // turn 485: say7
run_choice(2); // turn 486: click
run_choice(1); // turn 487: beep
run_choice(1); // turn 488: say13
run_choice(2); // turn 489: beep
run_choice(1); // turn 490: say15
run_choice(3); // turn 491: say14
run_choice(6); // turn 492: say8
run_choice(4); // turn 493: say1
run_choice(2); // turn 494: click
run_choice(6); // turn 495: say14
run_choice(6); // turn 496: beep
run_choice(2); // turn 497: click
run_choice(1); // turn 498: beep
run_choice(1); // turn 499: say6
run_choice(2); // turn 500: beep
run_choice(4); // turn 501: say5
run_choice(4); // turn 502: beep
run_choice(3); // turn 503: click
run_choice(5); // turn 504: say17
run_choice(2); // turn 505: say8
run_choice(6); // turn 506: say9
run_choice(1); // turn 507: say17
run_choice(1); // turn 508: say14
run_choice(2); // turn 509: say8
run_choice(1); // turn 510: say1
run_choice(4); // turn 511: say13
run_choice(3); // turn 512: say18
run_choice(6); // turn 513: say3
run_choice(2); // turn 514: say14
run_choice(6); // turn 515: say7
run_choice(2); // turn 516: beep
run_choice(1); // turn 517: say11
run_choice(5); // turn 518: beep
run_choice(5); // turn 519: say1
run_choice(1); // turn 520: beep
run_choice(4); // turn 521: beep
run_choice(1); // turn 522: click
run_choice(6); // turn 523: say12
run_choice(3); // turn 524: beep
run_choice(1); // turn 525: click
run_choice(1); // turn 526: beep
run_choice(5); // turn 527: say15
run_choice(6); // turn 528: say14
run_choice(3); // turn 529: say13
run_choice(2); // turn 530: say17
run_choice(5); // turn 531: say10
run_choice(5); // turn 532: say10
run_choice(3); // turn 533: say13
run_choice(2); // turn 534: beep
run_choice(4); // turn 535: say7
run_choice(1); // turn 536: say16
run_choice(1); // turn 537: say3
run_choice(2); // turn 538: click
run_choice(1); // turn 539: beep
run_choice(1); // turn 540: click
run_choice(5); // turn 541: say6
run_choice(2); // turn 542: say3
run_choice(5); // turn 543: say18
run_choice(5); // turn 544: say12
run_choice(5); // turn 545: beep
run_choice(3); // turn 546: say16
run_choice(1); // turn 547: beep
run_choice(3); // turn 548: say15
run_choice(3); // turn 549: say13
run_choice(4); // turn 550: say10
run_choice(5); // turn 551: beep
run_choice(1); // turn 552: click
run_choice(6); // turn 553: say18
run_choice(5); // turn 554: say2
run_choice(1); // turn 555: beep
run_choice(6); // turn 556: beep
run_choice(3); // turn 557: say8
run_choice(1); // turn 558: say9
run_choice(4); // turn 559: say5
run_choice(5); // turn 560: say17
run_choice(6); // turn 561: say12
run_choice(2); // turn 562: click
run_choice(2); // turn 563: beep
run_choice(1); // turn 564: say17
run_choice(2); // turn 565: say13
run_choice(1); // turn 566: say16
run_choice(1); // turn 567: say9
run_choice(3); // turn 568: say18
run_choice(3); // turn 569: say5
run_choice(1); // turn 570: say17
run_choice(4); // turn 571: say11
run_choice(5); // turn 572: say10
run_choice(1); // turn 573: say13
run_choice(1); // turn 574: beep
run_choice(4); // turn 575: beep
run_choice(1); // turn 576: say11
run_choice(2); // turn 577: say4
run_choice(4); // turn 578: beep
run_choice(3); // turn 579: beep
run_choice(3); // turn 580: say7
run_choice(4); // turn 581: say1
run_choice(2); // turn 582: beep
run_choice(4); // turn 583: beep
run_choice(1); // turn 584: say1
run_choice(2); // turn 585: click
run_choice(3); // turn 586: click
run_choice(1); // turn 587: say6
run_choice(4); // turn 588: say6
run_choice(5); // turn 589: say7
run_choice(3); // turn 590: beep
run_choice(4); // turn 591: say18
run_choice(1); // turn 592: beep
run_choice(1); // turn 593: say15
run_choice(6); // turn 594: beep
run_choice(5); // turn 595: say3
run_choice(4); // turn 596: say3
run_choice(5); // turn 597: say16
run_choice(4); // turn 598: say8
run_choice(3); // turn 599: say5
run_choice(4); // turn 600: beep
run_choice(4); // turn 601: say15
run_choice(4); // turn 602: say10
run_choice(3); // turn 603: say7
run_choice(1); // turn 604: say14
run_choice(5); // turn 605: beep
run_choice(5); // turn 606: say6
run_choice(1); // turn 607: say14
run_choice(1); // turn 608: say14
run_choice(4); // turn 609: say2
run_choice(6); // turn 610: say3
run_choice(3); // turn 611: say10
run_choice(5); // turn 612: beep
run_choice(2); // turn 613: beep
run_choice(6); // turn 614: say9
run_choice(1); // turn 615: click
run_choice(5); // turn 616: say4
run_choice(3); // turn 617: say7
run_choice(1); // turn 618: say1
run_choice(3); // turn 619: say2
run_choice(1); // turn 620: beep
run_choice(2); // turn 621: beep
run_choice(1); // turn 622: say9
run_choice(2); // turn 623: beep
run_choice(5); // turn 624: say4
run_choice(2); // turn 625: say5
run_choice(3); // turn 626: say7
run_choice(2); // turn 627: beep
run_choice(5); // turn 628: beep
run_choice(4); // turn 629: say3
run_choice(1); // turn 630: say11
run_choice(2); // turn 631: say13
run_choice(6); // turn 632: say16
run_choice(2); // turn 633: beep
run_choice(1); // turn 634: say4
run_choice(6); // turn 635: say14
run_choice(1); // turn 636: beep
run_choice(3); // turn 637: say13
run_choice(1); // turn 638: beep
run_choice(5); // turn 639: beep
run_choice(6); // turn 640: say12
run_choice(4); // turn 641: say2
run_choice(6); // turn 642: say11
run_choice(1); // turn 643: click
run_choice(2); // turn 644: say1
run_choice(1); // turn 645: say10
run_choice(2); // turn 646: say4
run_choice(3); // turn 647: say12
run_choice(4); // turn 648: say1
run_choice(1); // turn 649: say6
run_choice(5); // turn 650: say13
run_choice(3); // turn 651: say5
run_choice(5); // turn 652: say12
run_choice(1); // turn 653: say1
run_choice(3); // turn 654: say14
run_choice(3); // turn 655: say10
run_choice(5); // turn 656: say16
run_choice(1); // turn 657: click
run_choice(3); // turn 658: beep
run_choice(5); // turn 659: beep
run_choice(1); // turn 660: click
run_choice(4); // turn 661: say15
run_choice(1); // turn 662: say8
run_choice(2); // turn 663: say3
run_choice(2); // turn 664: say8
run_choice(1); // turn 665: beep
run_choice(1); // turn 666: beep
run_choice(2); // turn 667: say10
run_choice(2); // turn 668: beep
run_choice(3); // turn 669: say16
run_choice(2); // turn 670: say12
run_choice(3); // turn 671: say15
run_choice(4); // turn 672: say4
run_choice(1); // turn 673: beep
run_choice(1); // turn 674: click
run_choice(3); // turn 675: say4
run_choice(1); // turn 676: say16
run_choice(2); // turn 677: beep
run_choice(2); // turn 678: click
run_choice(6); // turn 679: say16
run_choice(3); // turn 680: say17
run_choice(6); // turn 681: beep
run_choice(6); // turn 682: beep
run_choice(1); // turn 683: say2
run_choice(2); // turn 684: click
run_choice(1); // turn 685: say7
run_choice(4); // turn 686: say4
run_choice(3); // turn 687: beep
run_choice(1); // turn 688: say12
run_choice(1); // turn 689: say1
run_choice(5); // turn 690: say1
run_choice(4); // turn 691: say13
run_choice(3); // turn 692: say5
run_choice(2); // turn 693: click
run_choice(3); // turn 694: say13
run_choice(6); // turn 695: say14
run_choice(5); // turn 696: say13
run_choice(1); // turn 697: click
run_choice(1); // turn 698: say16
run_choice(1); // turn 699: say2
run_choice(4); // turn 700: beep
run_choice(1); // turn 701: click
run_choice(4); // turn 702: say3
run_choice(6); // turn 703: beep
run_choice(2); // turn 704: say4
run_choice(2); // turn 705: beep
run_choice(6); // turn 706: say11
run_choice(2); // turn 707: click
run_choice(1); // turn 708: click
run_choice(1); // turn 709: say18
run_choice(1); // turn 710: say16
run_choice(6); // turn 711: say8
run_choice(4); // turn 712: say2
run_choice(2); // turn 713: say2
run_choice(2); // turn 714: beep
run_choice(6); // turn 715: beep
run_choice(1); // turn 716: beep
run_choice(2); // turn 717: beep
run_choice(1); // turn 718: say10
run_choice(3); // turn 719: beep
run_choice(2); // turn 720: beep
run_choice(1); // turn 721: say16
run_choice(3); // turn 722: say17
run_choice(6); // turn 723: beep
run_choice(2); // turn 724: say2
run_choice(2); // turn 725: say10
run_choice(5); // turn 726: beep
run_choice(3); // turn 727: say17
run_choice(4); // turn 728: say8
run_choice(1); // turn 729: say14
run_choice(1); // turn 730: click
run_choice(2); // turn 731: say4
run_choice(2); // turn 732: beep
run_choice(2); // turn 733: say2
run_choice(1); // turn 734: say15
run_choice(5); // turn 735: say7
run_choice(2); // turn 736: say17
run_choice(3); // turn 737: say11
run_choice(2); // turn 738: beep
run_choice(2); // turn 739: beep
run_choice(3); // turn 740: beep
run_choice(1); // turn 741: say18
run_choice(1); // turn 742: say7
run_choice(5); // turn 743: say2
run_choice(2); // turn 744: say9
run_choice(2); // turn 745: beep
run_choice(1); // turn 746: say7
run_choice(2); // turn 747: beep
run_choice(3); // turn 748: beep
run_choice(1); // turn 749: click
run_choice(2); // turn 750: say7
run_choice(5); // turn 751: say15
run_choice(6); // turn 752: say14
run_choice(2); // turn 753: say12
run_choice(2); // turn 754: say2
run_choice(2); // turn 755: beep
run_choice(5); // turn 756: say15
run_choice(6); // turn 757: say10
run_choice(4); // turn 758: beep
run_choice(2); // turn 759: say18
run_choice(2); // turn 760: say8
run_choice(6); // turn 761: say14
run_choice(6); // turn 762: say3
run_choice(5); // turn 763: beep
run_choice(2); // turn 764: beep
run_choice(1); // turn 765: click
run_choice(1); // turn 766: say13
run_choice(2); // turn 767: say16
run_choice(3); // turn 768: say3
run_choice(1); // turn 769: say10
run_choice(2); // turn 770: say17
run_choice(2); // turn 771: say11
run_choice(4); // turn 772: say18
run_choice(1); // turn 773: say18
run_choice(4); // turn 774: say11
run_choice(1); // turn 775: say15
run_choice(2); // turn 776: say8
run_choice(6); // turn 777: say3
run_choice(1); // turn 778: say8
run_choice(1); // turn 779: say2
run_choice(6); // turn 780: say9
run_choice(1); // turn 781: say14
run_choice(3); // turn 782: beep
run_choice(1); // turn 783: beep
run_choice(4); // turn 784: say16
run_choice(3); // turn 785: say16
run_choice(2); // turn 786: beep
run_choice(1); // turn 787: say6
run_choice(1); // turn 788: say14
run_choice(1); // turn 789: say18
run_choice(2); // turn 790: say11
run_choice(6); // turn 791: say1
run_choice(1); // turn 792: beep
run_choice(2); // turn 793: say11
run_choice(4); // turn 794: say6
run_choice(1); // turn 795: beep
run_choice(5); // turn 796: beep
run_choice(1); // turn 797: beep
run_choice(4); // turn 798: say5
run_choice(1); // turn 799: say11
run_choice(5); // turn 800: say4
run_choice(2); // turn 801: beep
run_choice(3); // turn 802: say15
run_choice(2); // turn 803: beep
run_choice(3); // turn 804: say3
run_choice(3); // turn 805: say18
run_choice(3); // turn 806: say3
run_choice(5); // turn 807: beep
run_choice(2); // turn 808: say3
run_choice(1); // turn 809: say18
run_choice(3); // turn 810: say13
run_choice(1); // turn 811: click
run_choice(6); // turn 812: beep
run_choice(1); // turn 813: say6
run_choice(4); // turn 814: say17
run_choice(3); // turn 815: say6
run_choice(3); // turn 816: say17
run_choice(1); // turn 817: say15
run_choice(1); // turn 818: say17
run_choice(3); // turn 819: say6
run_choice(3); // turn 820: say14
run_choice(5); // turn 821: say4
run_choice(2); // turn 822: say17
run_choice(1); // turn 823: say9
run_choice(3); // turn 824: say2
run_choice(5); // turn 825: say12
run_choice(2); // turn 826: beep
run_choice(1); // turn 827: click
run_choice(4); // turn 828: say10
run_choice(4); // turn 829: say2
run_choice(1); // turn 830: beep
run_choice(1); // turn 831: say7
run_choice(4); // turn 832: beep
run_choice(6); // turn 833: say16
run_choice(3); // turn 834: say4
run_choice(3); // turn 835: say8
run_choice(4); // turn 836: beep
run_choice(2); // turn 837: say8
run_choice(2); // turn 838: beep
run_choice(2); // turn 839: say6
run_choice(3); // turn 840: say5
run_choice(3); // turn 841: say13
run_choice(3); // turn 842: say3
run_choice(4); // turn 843: say16
run_choice(1); // turn 844: say12
run_choice(2); // turn 845: beep
run_choice(1); // turn 846: say7
run_choice(1); // turn 847: say1
run_choice(2); // turn 848: say4
run_choice(6); // turn 849: say18
run_choice(6); // turn 850: say16
run_choice(2); // turn 851: click
run_choice(2); // turn 852: say5
run_choice(4); // turn 853: say3
run_choice(4); // turn 854: say15
run_choice(6); // turn 855: say8
run_choice(5); // turn 856: say2
run_choice(3); // turn 857: beep
run_choice(1); // turn 858: say2
run_choice(4); // turn 859: say2
run_choice(6); // turn 860: beep
run_choice(5); // turn 861: say12
run_choice(2); // turn 862: beep
run_choice(1); // turn 863: beep
run_choice(1); // turn 864: say17
run_choice(1); // turn 865: beep
run_choice(4); // turn 866: say2
run_choice(4); // turn 867: say6
run_choice(2); // turn 868: say14
run_choice(2); // turn 869: beep
run_choice(2); // turn 870: say18
run_choice(2); // turn 871: beep
run_choice(1); // turn 872: say8
run_choice(6); // turn 873: say8
run_choice(3); // turn 874: say5
run_choice(2); // turn 875: say16
run_choice(2); // turn 876: click
run_choice(5); // turn 877: say1
run_choice(3); // turn 878: say11
run_choice(1); // turn 879: say13
run_choice(1); // turn 880: say7
run_choice(2); // turn 881: say5
run_choice(3); // turn 882: beep
run_choice(2); // turn 883: beep
run_choice(4); // turn 884: say16
run_choice(4); // turn 885: beep
run_choice(2); // turn 886: say12
run_choice(4); // turn 887: say16
run_choice(2); // turn 888: say8
run_choice(2); // turn 889: say17
run_choice(6); // turn 890: say13
run_choice(1); // turn 891: click
run_choice(2); // turn 892: say2
run_choice(3); // turn 893: say6
run_choice(5); // turn 894: say18
run_choice(3); // turn 895: beep
run_choice(1); // turn 896: say6
run_choice(3); // turn 897: say2
run_choice(3); // turn 898: say17
run_choice(6); // turn 899: say7
run_choice(5); // turn 900: beep
run_choice(4); // turn 901: say18
run_choice(2); // turn 902: say4
run_choice(3); // turn 903: say15
run_choice(2); // turn 904: beep
run_choice(2); // turn 905: click
run_choice(4); // turn 906: say14
run_choice(3); // turn 907: click
run_choice(2); // turn 908: say12
run_choice(1); // turn 909: say6
run_choice(3); // turn 910: beep
run_choice(1); // turn 911: say2
run_choice(1); // turn 912: click
run_choice(3); // turn 913: say1
run_choice(5); // turn 914: say11
run_choice(2); // turn 915: say15
run_choice(1); // turn 916: say16
run_choice(1); // turn 917: beep
run_choice(4); // turn 918: say15
run_choice(1); // turn 919: beep
run_choice(1); // turn 920: say17
run_choice(4); // turn 921: beep
run_choice(1); // turn 922: beep
run_choice(1); // turn 923: beep
run_choice(6); // turn 924: beep
run_choice(2); // turn 925: say1
run_choice(1); // turn 926: beep
run_choice(2); // turn 927: say3
run_choice(2); // turn 928: say11
run_choice(3); // turn 929: beep
run_choice(1); // turn 930: say10
run_choice(6); // turn 931: say6
run_choice(1); // turn 932: click
run_choice(1); // turn 933: say14
run_choice(1); // turn 934: say14
run_choice(6); // turn 935: say6
run_choice(5); // turn 936: say9
run_choice(3); // turn 937: say8
run_choice(1); // turn 938: say6
run_choice(2); // turn 939: say5
run_choice(2); // turn 940: say6
run_choice(4); // turn 941: beep
run_choice(6); // turn 942: say3
run_choice(2); // turn 943: beep
run_choice(4); // turn 944: say12
run_choice(1); // turn 945: say7
run_choice(1); // turn 946: say2
run_choice(3); // turn 947: say3
run_choice(3); // turn 948: beep
run_choice(1); // turn 949: say5
run_choice(5); // turn 950: say5
run_choice(4); // turn 951: beep
run_choice(3); // turn 952: say17
run_choice(5); // turn 953: beep
run_choice(1); // turn 954: click
run_choice(5); // turn 955: say15
run_choice(1); // turn 956: say13
run_choice(1); // turn 957: say16
run_choice(1); // turn 958: click
run_choice(1); // turn 959: click
run_choice(1); // turn 960: say4
run_choice(1); // turn 961: beep
run_choice(2); // turn 962: beep
run_choice(6); // turn 963: say9
run_choice(1); // turn 964: say14
run_choice(1); // turn 965: click
run_choice(1); // turn 966: click
run_choice(1); // turn 967: say1
run_choice(2); // turn 968: say7
run_choice(6); // turn 969: say18
run_choice(3); // turn 970: click
run_choice(2); // turn 971: beep
run_choice(4); // turn 972: beep
run_choice(4); // turn 973: say7
run_choice(5); // turn 974: say6
run_choice(2); // turn 975: say2
run_choice(2); // turn 976: say18
run_choice(5); // turn 977: say5
run_choice(2); // turn 978: beep
run_choice(3); // turn 979: say12
run_choice(2); // turn 980: say3
run_choice(1); // turn 981: beep
run_choice(2); // turn 982: say9
run_choice(5); // turn 983: beep
run_choice(3); // turn 984: say8
run_choice(1); // turn 985: say11
run_choice(6); // turn 986: say12
run_choice(4); // turn 987: say5
run_choice(1); // turn 988: say5
run_choice(2); // turn 989: beep
run_choice(1); // turn 990: click
run_choice(2); // turn 991: say3
run_choice(4); // turn 992: say16
run_choice(1); // turn 993: click
run_choice(6); // turn 994: beep
run_choice(1); // turn 995: click
run_choice(6); // turn 996: say6
run_choice(1); // turn 997: beep
run_choice(1); // turn 998: say15
run_choice(3); // turn 999: say17

            break;
        case 536:
            distentionPills();
            break;
        case 580:
            run_choice(2);
            run_choice(4);
            run_choice(1);
            break;
        case 627:
            run_choice(to_int(get_property("chibiChoice1")));
            run_choice(to_int(get_property("chibiChoice2")));
            run_choice(7);
            break;
        case 696:
            if (get_property("maraisDarkUnlock") == "false"){
                run_choice(1);
            }
            if (get_property("maraisWildlifeUnlock") == "false"){
                run_choice(2);
            }
            break;
        case 697:
            if (get_property("maraisCorpseUnlock") == "false"){
                run_choice(1);
            }
            if (get_property("maraisWizardUnlock") == "false"){
                run_choice(2);
            }
            break;
        case 698:
            if (get_property("maraisBeaverUnlock") == "false"){
                run_choice(1);
            }
            if (get_property("maraisVillageUnlock") == "false"){
                run_choice(2);
            }
            break;
        case 785:
            if (have_equipped($item[candy cane sword cane]))
                run_choice(4);
            run_choice(6);
            break;
        case 918:
            if (to_int(today_to_string()) > to_int(format_date_time("yyyy-MM-dd",get_property("umdLastObtained"),"yyyyMMdd"))){
                run_choice(1);
            } else {
                run_choice(3);
                run_choice(2);
            }
            break;
        case 919:
            if (to_int(get_property("_sloppyDinerBeachBucks")) < 4){
                run_choice(1);
            } else {
                run_choice(6);
            }
            break;
        case 923:
            if (get_property("candyCaneSwordBlackForest") == "false" && have_equipped($item[candy cane sword cane]))
                run_choice(5);
            run_choice(1);
            run_choice(1);
            break;
        case 989:
            print (ESPmission(page));
            break;
        case 1076:
            if (get_property("mayoMinderSetting") == "")
                run_choice(2);
            else
                run_choice(6);
            break;
        case 1114: {
            string [int] choices = available_choice_options();
            foreach num, choice_text in choices {
                print(`{num}: {choice_text}`);
            }
            foreach task in $strings[moonbeams,blood,bolts, ice, chicken, chum, milk, rain]{
                foreach num, choice_text in choices {
                    if (contains_text(choice_text,task)){
                        run_choice(num);
                        exit;
                    }
                }
            }
            run_choice(1);
            break;
        }
        case 1115:
            if (get_property("_VYKEALoungeRaided") == "false"){
                run_choice(4);
            } else{
                run_choice(3);
            }
            break;
        case 1116:
            if (get_property("_iceHotelRoomsRaided") == "false"){
                run_choice(5);
            } else{
                run_choice(3);
            }
            break;
        case 1203:
            run_choice(4);
            break;
        case 1468:
            run_choice(4);
            run_choice(3);
            break;
        case 1470:
            run_choice(4);
            run_choice(2);
            break;
        case 1473:
            run_choice(4);
            run_choice(1);
            break;
        case 1474:
            run_choice(4);
            run_choice(2);
            break;
        case 1483:
            run_choice(1);
            run_choice(3);
            break;
        case 1497:
            if (dayType() == 0)
                run_choice(2);
            else if (have_effect($effect[shadow affinity]) > 10){
                run_choice(2);
            } else if (get_property("rufusDesiredEntity") == "shadow scythe" || get_property("rufusDesiredEntity") == "shadow spire"){
                if (available_amount($item[wicker slicker]) == 0 || !have_skill($skill[shell up]))
                    run_choice(2);
                else
                    run_choice(1);
            } else{
                run_choice(1);
            }
            break;
        case 1331: {
            // I Voted! booth: best monster for g=, best two distinct initiatives for local[].
            int[int] lp = voteLocalPicks();
            visit_url("choice.php?whichchoice=1331&option=1&g=" + voteMonsterPick()
                + "&local[]=" + lp[0] + "&local[]=" + lp[1]);
            break;
        }
        case 1500:
            if (get_property("_shadowForestLooted") == "false")
                run_choice(3);
            else
                run_choice(2);
            break;
        case 1525:
            run_choice(bestDartsOption());
            break;
        case 1557:
            if (get_property("subscript") == "peridot")
                run_choice(2);
            if (my_location() == $location[the black forest]){
                if (item_amount($item[broken wings]) == 0){
                    run_choice(1, "bandersnatch=416");
                } else if (item_amount($item[sunken eyes]) == 0){
                    run_choice(1, "bandersnatch=414");
                }
            }
            if (my_location() == $location[Cobb's Knob Laboratory])
                run_choice(1, "bandersnatch=86");
            if (my_location() == $location[The Caliginous Abyss])
                run_choice(1, "bandersnatch=1374");
            if (my_location() == $location[Madness Bakery])
                run_choice(1, "bandersnatch=1748");
            if (my_location() == $location[The Glacier of Jerks])
                run_choice(1, "bandersnatch=1139");
            if (my_location() == $location[barf mountain])
                run_choice(1, "bandersnatch=1760");
            if (my_location() == $location[guano junction])
                run_choice(1, "bandersnatch="+ to_int($monster[doughbat]));
            if (my_location() == $location[the marinara trench] && my_class() == $class[accordion thief])
                run_choice(1, "bandersnatch=763");
            else {
                run_choice(2);
            }
            break;
        case 1562: {
            string [int] choices = available_choice_options();
            string [int] wanted;
            if (get_property("script") == "FreeKill")
                wanted[count(wanted)] = "ix your parents";
            wanted[count(wanted)] = "investment tips";
            if (dayType() == 0){
                foreach str in $strings[when they were young,Stop your arch-nemesis as a baby,Take the long odds on the trifecta,Hey, free gun!,Borrow meat from your future,Draw a goatee on yourself,Plant some seeds in the distant past,Peek in on your future,Plant some trees and harvest them in the future,Steal a cupcake from young Susie,Borrow a cup of sugar from yourself,Steal a club from the past,Go back and write a best-seller,Go back and take a 20-year-long nap]
                    wanted[count(wanted)] = str;
            }
            wanted[count(wanted)] = "Steal from your future self";
            foreach i, text in wanted {
                foreach num, choice_text in choices {
                    if (contains_text(choice_text, text)){
                        run_choice(num);
                        exit;
                    }
                }
            }
            break;
        }
        case 1596:
            set_property("NCtoC","true");
            run_choice(3);
            break;
    }
}
