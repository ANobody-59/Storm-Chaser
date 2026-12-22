import json, re, sys
P = {}
P["calm"] = [
"is it tornado warned yet", "sky's got that green tint", "that's a wall cloud forming right??", "watch the base of that cell",
"rotation on radar, west side", "hook echo on the radar app", "the outlook had this area highlighted all day", "cap's gonna break soon",
"towers going up fast", "that updraft is EXPLODING", "look at the striations", "mothership vibes forming",
"inflow is cranking, feel that wind", "dew points are juiced today", "it's just a scud bomb, chill", "scud or funnel?? zoom in",
"lowering under the base!", "is that lowering rotating", "nah that's scud lol", "chat calling every cloud a tornado again",
"pan right, the base is lowering", "warning just went out for my county", "radar has a couplet", "velocity scan looks tight",
"tornado watch until 9", "the air feels weird and warm", "dead calm, that's not good", "birds stopped chirping",
"hail core is north of you, stay south", "don't core punch pls", "rear flank is gonna wrap around",
"you're in a good spot for now", "get east of it", "road options look bad over there", "check the road network first",
"sirens just went off in {place}", "{place} under a warning rn", "watching from {place}, sky is dark green", "how far is it from {place}",
"{dist} out and it already looks mean", "{user} you seeing this base?", "{viewers} people waiting for touchdown", "hi from {place}, we're in the watch box",
"cell to your southwest looks healthier", "this is the tail end charlie for sure", "anvil is huge from here", "storm's moving like 40 mph",
"ok that's a beaver tail", "mammatus on the backside, pretty", "is it gonna drop?", "plz drop plz drop", "not dropping yet", "chasing is 90% waiting",
"the wind just shifted toward it", "inflow tail pointing right at it",
]
P["rain"] = [
"it's getting rain wrapped", "can't see the base anymore", "rain curtain coming around", "it's in the RFD rain now",
"you're in the hail core, get out", "HAIL", "hail's ping pong sized", "that hail sounded like gravel", "windshield gonna crack",
"wrapped in rain = can't see it = bad", "where'd the funnel go??", "radar says it's right in that rain", "lost visual, reposition",
"rain-wrapped tornadoes are the worst", "the RFD is ripping", "RFD cut just slammed through", "gust front hitting you rn",
"you can hear the hail on the roof", "turn the wipers up lol", "is that a funnel behind the rain?", "I think I see it in the murk",
"lightning just backlit it!!", "the flash showed the funnel", "back up, it's coming out of the rain", "stay out of the bear's cage",
"you're in the bear's cage dude", "bear's cage = no", "the rain's going sideways into it", "inflow jets look nuts",
"it's sucking the rain in", "cloud base is touching the trees", "visibility's trash rn", "hydroplane warning lol", "keep an escape route",
"{place} getting hammered with hail", "{dist} and you still can't see it", "{user} it's wrapped right?", "{viewers} squinting at the rain",
"rain at {place} is insane rn", "tracking toward {place} on radar", "power out in {place} already", "{user} I can't see it either",
"the wall cloud is rain-free on the left side", "there's a clear slot opening", "clear slot = it's about to drop", "the clear slot is big now",
"ground's flooding fast", "the ditches are full", "this is the scary part", "you can't see what's coming",
]
P["core"] = [
"ROTATION", "that's rotating HARD", "it's spinning right above you", "the wall cloud is spinning", "funnel lowering!!",
"FUNNEL", "it's halfway down", "condensation funnel getting longer", "is it on the ground??", "dust whirl under it!",
"ground circulation!! it's a tornado", "TOUCHDOWN", "it's on the ground!!", "IT'S DOWN IT'S DOWN", "tornado tornado tornado",
"that's a rope", "skinny rope tornado", "it's a cone now", "it's widening", "it's getting fat", "it's turning into a wedge",
"that's a WEDGE", "mile wide wedge oh no", "satellite tornado on the left!", "there's two of them??", "that's a multi-vortex??",
"look at the subvortices", "the suction spots are wild", "the inflow is pulling you", "your hair is getting pulled toward it lol",
"you're too close", "you're WAY too close", "back up back up", "this is not a safe distance", "rear flank's wrapping, MOVE",
"sirens going crazy in the background", "hear that roar", "freight train sound for real", "it sounds like a jet engine",
"the power flashes!!", "power flashes = it's hitting stuff", "that's EF3 at least", "EF4 vibes", "it's gotta be EF2 minimum",
"debris cloud at the base", "you can see stuff orbiting it", "debris ball on radar confirmed", "TDS on radar, it's real",
"the condensation is all the way down", "the motion is insane", "it's crossing the road", "it's moving toward you??",
"is it coming at us", "{dist} from the funnel!!", "{place} get to shelter NOW", "{user} look, ground contact", "{viewers} watching a live touchdown",
"it's heading for {place}", "praying for {place}", "{dist}?? that's way too close", "{user} told you it'd drop",
]
P["eye"] = [
"GET IN THE VEHICLE", "GET IN THE CAR", "RUN", "GOGOGOGO", "IT'S RIGHT THERE", "YOU'RE IN IT",
"bro you're IN the tornado", "the camera's spinning", "I can't tell which way is up", "dude is flying??", "YOU GOT LIFTED",
"he's airborne", "chaser just went airborne LMAO", "you got yeeted", "THE FUNNEL ATE YOU", "you're inside the debris cloud",
"it's pitch black in there", "all I hear is roaring", "the roar is deafening", "my speakers can't handle this",
"cars getting thrown", "that car just flipped", "a whole truck went up", "vehicles orbiting the funnel", "the road is gone",
"you're getting dragged", "grab a fence post or SOMETHING", "get LOW", "get in a ditch", "ditch ditch ditch", "lay flat!!",
"you're on the ground, get up", "are you ok??", "chaser down chaser down", "you got knocked flat", "you good?? say something",
"oh no oh no oh no", "I'm so scared rn", "I'm covering my eyes", "I can't watch", "I CANNOT watch this but I am",
"this is the craziest stream ever", "this is going in a documentary", "storm chasing hall of fame", "nobody's been this close and streamed",
"history right here", "unhinged behavior", "certified lunatic", "this is reckless and I love it", "mom get the camera",
"someone call 911", "chat stop spamming, they need help", "EF5??", "multi-vortex right on top of you",
"the debris is everywhere", "{dist}!!! {dist}!!!", "{viewers} watching someone get thrown by a tornado", "{user} THEY'RE IN IT",
"{place} is getting wiped", "{user} I'm shaking", "it's over {place} right now", "{dist} from the center, GET OUT",
"camera's covered in mud", "the lens is just mud now", "it's literally sucking you in",
]
P["shot"] = [
"MONEY SHOT OMG", "that's the shot of the year", "the bolt right next to the funnel!!", "lightning lit up the whole funnel",
"POSTER SHOT", "frame that", "thumbnail of the year right there", "CLIPPED IT", "clip that NOW", "lightning + tornado combo",
"the lightning showed the whole wedge", "backlit funnel omg", "that's a magazine cover", "the contrast on that",
"perfect structure shot", "the bolt touched down next to it!", "chills from that shot", "goosebumps everywhere", "art.", "cinema.",
"best tornado shot I've seen", "how did you catch that", "the rope + lightning combo", "NAT GEO WISHES",
"weather channel would kill for that", "that strike was so close", "bolt from the blue!!", "THE FLASH", "nature's photoshop",
"screenshot screenshot", "wallpaper secured", "{viewers} saw that live", "{user} did you clip that", "that bolt hit near {place}",
"insta worthy fr",
]
P["dash"] = [
"floor it", "go east GO EAST", "don't drive into it", "is the road clear?", "drive drive drive",
"the wind is pushing the car", "car's shaking", "the car's getting pulled", "two hands on the wheel",
"hail on the windshield", "the windshield is cracking", "watch the power lines on the road", "downed lines ahead!",
"tree across the road, turn around", "U-turn U-turn", "dead end ahead", "don't get boxed in", "take the paved road",
"dirt road = mud = stuck", "you'll get stuck in that mud", "engine ON, always", "your escape route is behind you",
"pull over and film", "is this road going toward it?", "you're driving parallel, nice", "it's crossing in front of you!!",
"stop the car STOP", "back it up", "traffic jam of chasers lol", "chaser convoy behind you", "the cop just waved you off",
"don't go past the barricade", "{dist} and closing, drive", "head toward {place} to stay ahead", "{user} navigator mode",
"roads near {place} are blocked",
]
P["foot"] = [
"why are you OUT of the car", "get back in the car", "on foot with a tornado??", "the wind's gonna knock you over",
"your jacket is flapping like crazy", "lean into the inflow", "the inflow is pulling you forward", "debris is flying past your feet",
"don't stand in the open", "find a ditch, not a tree", "stay away from the power poles", "you're so small next to it",
"brave or crazy, can't decide", "both. brave AND crazy", "your shoes are gonna fly off", "dig your heels in",
"you're walking TOWARD it??", "turn around lmao", "the grass is laying flat", "sand blasting your face rn",
"the wind is screaming in your mic", "run back to the car NOW", "you're gonna get lifted", "hold the phone tight",
"is that dust hitting the lens", "you're in the inflow jet", "crouch down", "you got pushed lol",
"{dist} on FOOT??", "{user} they left the car", "{viewers} watching someone walk at a tornado", "the field near {place} is wild",
"that's a long run back", "I hope your legs are ready",
]
P["debris"] = [
"DEBRIS IN THE AIR", "a TRUCK just flew", "is that a car in the air??", "that was a whole car", "CAR CAR CAR",
"the cars are flying", "roof in the air", "fence panels everywhere", "sheet metal flying", "a trampoline just flew by lol",
"trampoline count: 1", "the classic flying trampoline", "a mailbox went by", "that's a shed", "lawn chairs orbiting",
"boards flying past", "insulation everywhere", "pieces of house in the sky", "that sign got ripped off", "stop sign folded",
"trash can went to space", "a cow?? no that's a tarp", "DUCK DUCK", "incoming from the left!!", "that almost hit you", "the van got hit",
"windows just exploded", "debris is lofted so high", "stuff is falling from the sky", "it's raining debris",
"paper and leaves falling everywhere", "the debris cloud is huge", "tree went down", "trees are getting debarked",
"power poles snapped", "transformers popping", "{dist} and debris is hitting you", "something from {place} just flew by",
"{user} did you see that car", "a cop car just flew lol",
]
P["join"] = [
"wait there's a TORNADO?", "just got here, is it on the ground?", "clicked the second I saw TORNADO", "notification said tornado live",
"saw the clip and came running", "is this live or a replay", "hello chat what's happening", "did I miss the touchdown",
"first time here, holy", "here for the tornado", "is that a real tornado", "how close are they", "who is this chaser",
"my friend said someone's chasing a tornado", "joined just in time", "tornado stream? say less", "how long has it been on the ground",
"hi everyone", "made it before the rope out", "am I late", "the algorithm knows me", "new here, why is chat screaming", "is it a wedge yet",
"hi from {place}, sirens off for now", "{user} sent me", "joining from {place}, sirens here too", "{viewers} watching?? whoa", "hello from {place}",
"first tornado stream ever", "storm nerd checking in", "woke up to sirens and found this", "came for the funnel",
"watching from my basement lol", "watching from the tornado shelter", "whats the EF rating",
]
P["tip"] = [
"", "", "", "", "", "for the windshield", "for the hail damage", "new tires fund", "for the bear's cage escape",
"stay safe pls", "for the touchdown", "for the wedge", "EF5 stream", "for that lightning money shot", "gas money, stay east",
"hail repair fund", "for the debris ball", "for your nerves", "for the new phone you'll need", "helmet fund",
"get a tornado shelter lol", "from a fellow tornado nerd", "keep the rotation coming", "for the rope out", "for the siren audio",
"tornado legend", "you're insane, take this", "for {place}", "{user} made me do it", "for the multi-vortex", "tornado tax",
"windshield wipers on me", "for the clear slot", "therapy fund after this", "bless the wipers",
]
P["ending"] = [
"it's roping out", "rope out time", "look at that rope out", "beautiful rope out", "it's lifting", "it's lifting off the ground",
"the funnel's going back up", "it dissipated", "rotation weakening", "the warning got cancelled", "sirens finally stopped",
"what a tornado", "GG tornado", "survived lol", "that was EF-insane", "rating it EF3 from my couch", "the survey team will be busy",
"damage path is gonna be long", "hope everyone in {place} is ok", "check on your neighbors", "what a tornado chase",
"best chase of the year", "I need to lie down", "my heart rate is finally down", "sunset behind the storm, wow",
"rainbow after the tornado", "clear skies coming", "that was the stream of the year", "same time next supercell?",
"post the touchdown clip pls", "see you next chase", "wait for the vod",
]
P["experimental_notice"] = [
"stream quality potato rn but that funnel tho",
"funnel looking kinda low-poly lol, still scary",
"my wifi is rendering this tornado in 240p",
"tornado looking WILD today, like a beta version",
"lowkey looks like an early build of a tornado lmao",
]

def norm(s):
    s = re.sub(r"\{\w+\}", "", s.lower())
    s = re.sub(r"[^a-z0-9 ]", "", s)
    return re.sub(r"\s+", " ", s).strip()

seen = {}
bad = 0
for k, lst in P.items():
    for m in lst:
        if m == "": continue
        n = norm(m)
        if n in seen:
            print("DUP", k, repr(m), "~", seen[n]); bad += 1
        seen[n] = (k, m)
        if len(m) > 60: print("LONG", m)
        if re.search(r"\{(?!dist\}|viewers\}|place\}|user\})", m): print("BADPH", m); bad += 1
if bad: sys.exit(1)

def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

def lua_list(lst, ind="        "):
    out, line = [], ind
    for s in lst:
        t = lua_str(s) + ", "
        if len(line) + len(t) > 120:
            out.append(line.rstrip()); line = ind
        line += t
    out.append(line.rstrip())
    return "\n".join(out)

places = ["Vice City", "the Leonida Keys", "Grassrivers", "Port Gellhorn", "Ambrosia", "Mount Kalaga",
 "Little Cuba", "Southside", "Midtown", "Downtown", "the airport", "the causeway", "the swamp road",
 "the trailer park", "the highway", "the glades", "the strip mall", "the motel by the highway",
 "the gas station", "the mangroves", "the citrus farms", "the fishing camp"]
names = ["wedge_watcher", "rope_out_rita", "hook_echo_hal", "couplet_cody", "wall_cloud_wes", "inflow_ines",
 "rfd_randy", "clear_slot_cleo", "bears_cage_bo", "funnel_fran", "touchdown_tess", "ef_rating_ed",
 "debris_ball_dot", "tds_tyler", "velocity_vee", "reflectivity_rae", "supercell_sam", "mesolow_mo",
 "updraft_ursa", "dryline_dex", "cap_bust_cal", "tail_end_charlie_fan", "beaver_tail_bri", "mammatus_mae",
 "scud_patrol", "not_a_funnel_ned", "dust_whirl_dee", "satellite_tor", "subvortex_sid", "multi_vortex_mia",
 "siren_sally", "basement_bob", "storm_shelter_sue", "tornado_alley_al", "watch_box_will", "warned_cell",
 "spotter_spencer", "ham_radio_hank", "chase_convoy", "core_punch_kyle", "hail_dent_hugo", "windshield_wendy",
 "trampoline_tracker", "flying_cow_fan", "grassrivers_gal", "gellhorn_gus", "ambrosia_ann", "kalaga_kid",
 "vicecitylocal", "radar_rita", "doppler_dan", "mesocyclone_max", "lightning_lena", "thunder_theo",
 "gator_in_a_ditch", "swamp_spotter", "citrus_farm_carl", "trailer_park_tina", "lurker_lyn", "worried_mom",
 "couch_chaser", "night_owl_noa", "blanket_burrito", "popcorn_pam"]
prefix = ["wedge", "rope", "funnel", "twister", "vortex", "hook", "inflow", "rfd", "supercell", "meso",
 "updraft", "hail", "siren", "debris", "radar", "doppler", "storm", "thunder", "gator", "swamp", "vice",
 "leonida", "glades", "citrus", "trailer", "basement", "shelter", "spotter", "chase", "wx", "ef5", "ef4",
 "dust", "spin", "whirl", "cyclone", "gust", "cloud", "lil", "big", "turbo", "mega", "old", "papa", "mama"]
suffix = ["chaser", "watcher", "spotter", "hunter", "rider", "nerd", "enjoyer", "fan", "_wx", "lord", "kid",
 "dad", "mom", "girl", "guy", "bro", "sis", "gang", "crew", "head", "junkie", "boss", "scout", "ranger",
 "driver", "lurker", "_live", "_tv", "_irl", "_og", "_fl", "_vc", "_jr", "_x2", "_99"]
nums = ["", "", "", "", "305", "786", "99", "88", "07", "22", "24", "2k", "x2", "1", "3", "5", "7",
 "11", "13", "42", "77", "101", "404"]

pools = [k for k in P if k != "experimental_notice"]
o = []
o.append("""--!strict
-- storm_chat_tornado.luau: Snapmatic LIVE chat content for TORNADO storms in the
-- Storm Chaser mod. Same shape as storm_chat.luau (pools, places, names, prefix,
-- suffix, nums, fill, name), so storm_chaser.luau can swap it in when
-- storm_type.tornado is true. All text is original.
-- Placeholders filled by fill(): {dist} {viewers} {place} {user}. ({zone} is not
-- used here: the main script's zone phrases are hurricane words.)
-- Pool mapping (by zone pay rate, same as the hurricane set):
--   calm = storm edge / waiting, rain = rain curtain / wall cloud,
--   core = inflow / touchdown, eye = in the funnel, plus shot, dash, foot,
--   debris, join, tip (notes after a tip, "" = no note), ending.
-- experimental_notice: a few lines chat can say now and then while the tornado
-- visuals are marked [EXPERIMENTAL].

local Chat = {}

Chat.pools = {""")
for k in pools:
    o.append(f"    {k} = {{\n{lua_list(P[k])}\n    }},")
o.append("}\n")
o.append(f"Chat.experimental_notice = {{\n{lua_list(P['experimental_notice'])}\n}}\n")
o.append(f"Chat.places = {{\n{lua_list(places)}\n}}\n")
o.append(f"Chat.names = {{\n{lua_list(names)}\n}}\n")
o.append(f"Chat.prefix = {{\n{lua_list(prefix)}\n}}\n")
o.append(f"Chat.suffix = {{\n{lua_list(suffix)}\n}}\n")
o.append(f"Chat.nums = {{\n{lua_list(nums)}\n}}\n")
o.append("""-- Replaces {key} placeholders with ctx[key]; unknown keys are left as they are.
function Chat.fill(msg: string, ctx: { [string]: string }): string
    local out = string.gsub(msg, "{(%w+)}", function(key: string): string?
        local v = ctx[key]
        if v ~= nil then
            return v
        end
        return nil
    end)
    return out
end

local function pick(list: { string }, rand: () -> number): string
    return list[math.floor(rand() * #list) + 1]
end

-- A chatter's name: about 40% handcrafted, the rest built from parts.
function Chat.name(rand: () -> number): string
    if rand() < 0.4 then
        return pick(Chat.names, rand)
    end
    local n = pick(Chat.prefix, rand) .. pick(Chat.suffix, rand)
    if rand() < 0.45 then
        n ..= pick(Chat.nums, rand)
    end
    return n
end

return Chat
""")
open("scripts/lib/storm_chat_tornado.luau", "w").write("\n".join(o))
for k in P: print(k, len(P[k]))
print("total pools", sum(len(P[k]) for k in pools))
