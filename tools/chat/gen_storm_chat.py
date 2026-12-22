import random, json, re
random.seed(7)

def combos(bodies, leads, tails=("",), per=3):
    """Each body appears bare plus with up to `per-1` lead-in/tail variants."""
    out=[]
    for b in bodies:
        out.append(b)
        opts=[(l,t) for l in leads for t in tails if (l or t)]
        random.shuffle(opts)
        for l,t in opts[:per-1]:
            s=(l+" "+b if l else b)+t
            out.append(s)
    return out

LEADS_CASUAL=["bro","yo","ok","nah","wait","dude","lmao","omg","man","ngl","honestly","bruh","lol","yooo"]
TAILS=[""," lol"," fr"," !!"," xD"," :O","??"," haha"]

calm_bodies=[
"where's the storm at","skies looking sus","first","drive faster","that cloud wall tho","radar says it's close","is this live","go go go",
"just a little drizzle so far","the sky out there looks like a bruise","green sky = bad news","radar loop looks nasty","pressure's dropping fast where I am",
"is that the outer band","clouds moving way too fast","calm before the storm vibes","you're gonna need more gas","hydrate before the chaos",
"the birds already left","weirdly quiet right now","everyone at the store buying water lol","who else got the alert on their phone",
"the gulls are flying inland, not good","feels like the air is heavy","wind's picking up a little","those clouds are stacked tall",
"show us the horizon","pan left, I saw a flash","that shelf cloud is gorgeous","the storm looks huge on the radar",
"what category is this one","is it heading for the coast","are you gonna chase it all night","how far out is it",
"we need a map overlay","bring snacks","the palm trees are starting to sway","traffic looks light, everyone stayed home",
"hope your tires are good","drive safe till it hits","weather station says landfall soon","I can see it from my balcony too",
"the sunset is so orange right now","eerie light today","radar nerds assemble","the storm cell is moving fast",
"chase mode activated","been waiting all day for this","setting an alarm for when it gets close","lowkey nervous already",
"my dog is hiding under the bed","boarded up my windows this morning","the beach is empty","the ocean looks angry from here",
"I love chase streams","you were here last storm too right","how long have you been chasing","first time catching you live",
"what's your plan when it hits","stay on the main roads","do you have a backup battery","stream quality looking crispy",
"cloud to cloud lightning way out there","faint thunder in your audio","those clouds look like they're boiling","clouds are rotating??",
"time to fill the tank","the gas station line is wild today","I'm watching from work don't tell my boss","grabbed popcorn",
"chat is so calm right now","wake me up when it gets wild","the waiting is the worst part","can you get closer already",
"sky is turning purple","that's a mean looking anvil","the air smells like rain already","outer bands soon I bet",
"is the causeway still open","heard they closed some roads","my power flickered just now","everyone stock up on batteries",
]
calm_templates=[
"storm's still {dist} away?? speed up","watching from {place}, nothing yet here","{place} gang where you at","{user} you watching this too?",
"{viewers} people waiting for chaos","sky over {place} looks wild right now","radar has it heading toward {place}","{dist} out and I'm already nervous",
"hi from {place}!","{user} said it'd be calm, look at that sky","how long till {place} gets hit","{viewers} watching already, insane",
]
rain_bodies=[
"rain's coming down hard","wipers on max","you're getting soaked","the palms are bending","get closer","streets flooding already",
"my roof is leaking watching this","the sound of that rain","sideways rain already","you can barely see the road","puddles everywhere",
"that's a lot of water","the gutters can't keep up","hydroplaning risk is real","your lens is soaked","wipe the camera",
"rain sounds so relaxing tho","bands are getting thicker","visibility is zero","headlights on!","the drains are overflowing",
"that car just sprayed a wave","it's raining at my place now too","wish I was there honestly","no wish I was NOT there",
"those gusts are getting strong","trash cans rolling down the street","umbrella would be useless here","the water is ankle deep",
"traffic lights swinging","the rain just got heavier","this is the good stuff","rain bands looking spicy","the palm fronds are flying",
"wet camera gang","ok now it feels like a storm","you hear that wind","the windshield is a waterfall","water on the road is rising",
"don't drive through that","turn around don't drown","that's a river now","the sound design of this stream","rain hitting the roof sounds insane",
"stay away from the flooded lots","keep going towards the core","band after band","it's getting dark fast","the clouds just opened up",
"I can hear the thunder rumbling","the rain is coming in waves","street lights flickering","lots of branches down",
"nobody else out on the road","you and like two trucks out there","that's a bus stop getting blasted","I'd be home in a blanket rn",
"grey everywhere","the drizzle phase is over","raindrops the size of grapes","wind keeps shifting","the storm drains are gurgling",
"this rain is personal","feels like the sky is falling","hold the camera steady","shaky cam is part of the vibe","keep rolling",
]
rain_templates=[
"it's pouring in {place} too","{dist} from the core and it's already this bad","{place} streets are flooding rn","{user} called it, rain bands hit",
"{viewers} watching you get soaked","the rain just reached {place}","stay safe out there, love from {place}","{user} are you seeing this water",
"{dist} to go, keep pushing","raining sideways in {place} right now",
]
core_bodies=[
"LIGHTNING","bro that thunder","you're insane","this is the real content","stay safe out there","the wind!!","power's out at my place",
"clip that","how is the stream still up","that thunder rattled my headphones","another flash!!","the sky is lit up","so much lightning",
"count the seconds between flash and boom","that one was close","you're in the thick of it now","the wind is howling","chills",
"this is why I watch","WHAT was that","that strike was massive","I jumped out of my chair","my cat ran away from the speaker",
"the trees are bending sideways","shingles flying off roofs","is that a transformer blowing","the power lines are swaying",
"green flash = transformer","every 5 seconds another strike","nonstop thunder","you can feel the pressure","the core is no joke",
"those gusts are brutal","hold onto something","you're braver than me","this is cinema","peak storm content","goosebumps",
"the rain is horizontal now","everything is shaking","stop sign spinning","a whole tree just went down","debris everywhere",
"they should pay you double for this","news crews wish they had this angle","best chase stream I've seen","no one else is this close",
"the thunder is constant","lightning crawling across the sky","spider lightning!!","the sky turned purple","ok this is getting scary",
"is the van holding up","keep the engine running","the lights went out on that whole block","the core is massive",
"that boom was felt in my chest","my windows are rattling and I'm miles away","straight up war zone","how are you still standing",
"the noise is unreal","turn your volume up chat","turn your volume DOWN chat","my ears","the camera mic is clipping lol",
"that was a triple strike","lightning hit the water","the sea is going crazy","waves crashing over the wall","the gusts are insane",
"pray for the palm trees","the palms are folding in half","awnings ripped off","a sign just flew past","you're getting pushed by the wind",
"plant your feet","brace brace brace","hold the phone tighter","we're all holding our breath","this is the scariest stream ever",
"stay low","no way that tree survives","another one!!","keep filming","this is going viral","everyone share the stream",
]
core_templates=[
"{dist} from the eye and it's already this crazy","lightning over {place} right now too","{viewers} watching this madness","{user} you seeing these strikes??",
"power's out across {place}","the core is heading for {place}","love from {place}, stay safe","{dist} to the eye, you're nuts","{user} I told you it'd get wild",
"thunder shook my whole house in {place}",
]
eye_bodies=[
"YOU'RE IN THE EYE","get out of there","this is history","my mom is watching this","absolute madness","NO WAY","the WIND bro",
"this stream is going everywhere","Weazel is gonna pay big for this","the eye wall!!!","you're actually in it","I can't breathe watching this",
"this is insane","HOLY","we're witnessing history","you're the craziest chaser alive","EVERYTHING is flying","is that a roof",
"no one has ever streamed this","record this forever","category 5 energy","the sound is like a jet engine","freight train noise",
"you need to find cover","is your car still there","get behind a wall","the whole street is moving","the air is just water",
"you're getting blasted","STAY ON YOUR FEET","the camera is shaking so hard","screenshot this moment","legend status",
"hall of fame chase","this is unhinged","I'm screaming","I'm literally shaking","my heart rate is through the roof",
"the clouds are spinning around you","you can see the eye wall rotating","the rotation is unreal","winds have to be 150+",
"that's the eye wall right there","look up!!","you can see the sky through the eye??","the wall of cloud is right there",
"turn around and look at that","your hair is going crazy lol","ok you're actually insane","respect but also please leave",
"someone call this person's family","I can't look away","front page tomorrow","the news is gonna use this footage",
"how is the phone still recording","get in the van","the van is rocking","stay away from the windows","glass everywhere",
"the roofs are peeling off","debris is flying past the camera","that chair just flew by","duck!!","the noise!!!",
"this is a movie","no movie could do this","peak of the storm","the pressure must be so low","ears popping just watching",
"everything is sideways","the rain feels like needles","you can't even see 10 meters","pure white out there","total chaos",
"keep going we're with you","we believe in you","this is the moment","100k viewers incoming","clip it clip it clip it",
"my house is shaking from the speakers","this is the scariest thing I've seen","no words","speechless","I need a minute",
]
eye_templates=[
"{viewers} people watching you in the eye wall","{dist} from the dead center, unreal","{place} is gonna get wrecked","{user} we're watching history",
"love from {place}, please be safe","{dist} from the center and still filming??","{viewers} watching, this is going everywhere","{user} are you seeing this",
"the eye is heading to {place}","everyone in {place} stay inside",
]
shot_bodies=["CLIPPED","THAT STRIKE","insane shot","it almost hit you","frame that one","ok that was crazy","replay replay replay",
"PERFECT SHOT","perfectly framed","money shot!!","that's the thumbnail","print that and hang it","no way you caught that",
"right in the frame","cinematic","that's going on the news","I saw that one from my window","how did you time that",
"best strike of the night","that one lit up everything","that was a bolt from the heavens","clean strike","SHEESH",
"photographer of the year","wallpaper material","slow mo that please","the timing!!","you're a pro","LET'S GOOO",
"the flash blinded me","chat did you see that","did that hit a pole","that branched out everywhere","that was so close",
"bro got lucky","skill not luck","WOW","WOWWW","the whole sky lit up pink","purple lightning!!","that's the shot",
]
dash_bodies=["dashcam stream lets go","eyes on the road","that van is built different","hold the wheel","hydroplaning incoming",
"the van is a tank","both hands on the wheel","dashcam angle is so good","drive slow through the water","watch the branches",
"wipers working overtime","that puddle was a lake","you're swerving a bit","careful at that intersection","traffic light is out",
"treat it like a 4 way stop","van's rocking in the gusts","the windshield is a waterfall","defrost on!","your headlights are clutch",
"nice driving","smooth","road chase vibes","this van has seen things","the van needs a name","name the van Thunder",
"name it Big Blue","name it the Gator Wagon","name it Brenda","van ASMR","the engine sound with the rain",
"don't stop in the flood","keep moving","gas check?","mirror check","is that a downed line ahead","go around that tree",
"you're the only one driving","police are gonna pull you over lol","everyone else evacuated and you drove IN","dashcam POV is terrifying",
"the wind is pushing the van","the steering must be crazy","that gust moved the whole van","tires holding up","you're drifting",
"drive towards the core","turn left at the next road","GPS says go straight","take the causeway","stay off the bridge",
]
dash_templates=["drive towards {place}","{dist} to go, floor it","the van is heading into {place}","{user} the van is a beast",
"{viewers} riding shotgun","roads in {place} look flooded","take the long way around {place}"]
foot_bodies=["you're ON FOOT??","get back in the van","on foot is wild","respect for walking out there","hold your phone tight",
"watch your step","the wind is gonna knock you over","your footsteps in the water lol","you're soaked for sure","lean into the wind",
"careful of the power lines","don't stand near the trees","stay close to the van","find a wall to hide behind","you're walking into it??",
"the camera is shaking from the wind","pure courage","bravest chaser ever","walking in a hurricane is crazy","that's commitment",
"your clothes are flapping like crazy","hold onto that railing","duck if anything flies","eyes up!","wear a helmet next time",
"the rain must sting","are your shoes full of water","your hands must be freezing","so close to the action","boots on the ground",
"on foot pays off, look at the shot","stay on the sidewalk","flooded street on foot is risky","careful the drains are open",
"don't step in that water","the gusts are knocking signs over","you're tiny compared to that storm","walking cam is so immersive",
]
debris_bodies=["DEBRIS","that bin just flew","was that a chair","a CONE just flew by","the parasol is gone","boxes everywhere",
"trash bags flying","something hit the wall","incoming!!","duck!!!","that cooler flew past you","the bucket lol",
"cardboard tornado","everything is airborne","the street is a wind tunnel","that sign is spinning","watch the flying chairs",
"lawn chair airlines","someone's patio is in the sky","a whole bin just rolled past","that was close to your head",
"keep your head down","stuff is flying everywhere","debris field!!","the wind picked up everything","beach umbrella said bye",
"that cone has places to be","the trash is going on vacation","flying garbage arc","it's raining chairs","the cooler is going to the keys",
"yikes","something big flew left","look out behind you","the air is full of junk","that's dangerous","stay behind cover",
]
join_bodies=["just got here what did I miss","who's this","hi chat","just joined","is this real","found this on the feed",
"came from the clips","my friend sent me this","wait this is live??","first time here","hello from the couch","hey everyone",
"what's going on","is that a hurricane","yo what is this","new here","how long has this been live","whoa","just tuned in",
"saw the alert and found this","the algorithm brought me here","who's the chaser","what's the van for","hi from work",
"joining the chase","here for the lightning","I heard someone's in the eye wall","made it!","late to the party","checking in",
"whats the storm called","what category","sub'd","following","is it safe there","hello hello",
]
join_templates=["hi from {place}","joining from {place}","{user} sent me here","{viewers} watching?? wow","just got here from {place}",
"{user} hey!","watching from {place}, it's calm here"]
tip_notes=["for the gas money","stay safe","get closer","for the strike","legend","","","","","","buy the van some tires","keep going",
"hydrate","great stream","for your lens cleaner","coffee money","from {place}","be careful","for the dashcam","new wipers",
"you earned it","thanks for streaming","hall of fame","for the money shot","drive safe","respect","GG","take a break after",
"from a fellow chaser","for snacks","clip that","more lightning pls","eye wall fund","ty for the content","insane stream",
"get a helmet","bless","for the van repairs","stay out of the water","heck yeah","keep the camera rolling","for the fuel",
"for the next storm","{user} told me to","you're nuts","love the stream","new mic fund","weather nerd approved","lol",
"best chaser in {place}","for the hot shower after","towel money","dry socks fund",
]
end_bodies=["it's dying down","the storm is weakening","rain's letting up","that was incredible","GG storm","what a ride",
"I need a nap after that","best stream ever","the sky is clearing","last few gusts","it's over?","the wind dropped a lot",
"look at the clouds breaking up","so much damage out there","hope everyone's ok","stay safe going home","what a chase",
"when's the next storm","same time next storm?","I'll be back for the next one","that was unreal","you survived lol",
"the sun is coming back","rainbow incoming?","cleanup time","post the highlights","Weazel better pay up","tired just watching",
"ty for the stream","we did it chat","history made","the eye passed","clouds are thinning","gg wp",
"sleep well tonight","great job","10/10 chase","can't wait for the vod","that was worth staying up for","respect",
]
TEMPLATE_HINT=None

pools={}
pools["calm"]=combos(calm_bodies,LEADS_CASUAL,TAILS,per=2)+calm_templates
pools["rain"]=combos(rain_bodies,LEADS_CASUAL,TAILS,per=2)+rain_templates
pools["core"]=combos(core_bodies,LEADS_CASUAL,TAILS,per=2)+core_templates
pools["eye"]=combos(eye_bodies,LEADS_CASUAL,TAILS,per=2)+eye_templates
pools["shot"]=combos(shot_bodies,["","bro","yo","omg","dude","ok"],["!!",""," lol"," :O"],per=2)
pools["dash"]=combos(dash_bodies,["","yo","bro","ok","careful"],[""," lol"," !!"],per=2)+dash_templates
pools["foot"]=combos(foot_bodies,["","bro","yo","dude","man"],[""," lol"," !!"],per=2)
pools["debris"]=combos(debris_bodies,["","bro","yo","LOL","omg"],[""," lol"," !!"," :O"],per=2)
pools["join"]=join_bodies+join_templates
pools["tip"]=tip_notes
pools["ending"]=combos(end_bodies,["","ok","man","wow"],[""," lol"," !!"],per=1)

# clean + dedupe across all pools (keep first occurrence)
seen=set(); total=0
for k in pools:
    out=[]
    for m in pools[k]:
        m=re.sub(r"\s+"," ",m).strip()
        key=m.lower()
        if k=="tip" and m=="":
            out.append(m); continue
        if key in seen: continue
        seen.add(key); out.append(m)
    pools[k]=out
counts={k:len(v) for k,v in pools.items()}
print(counts, "total", sum(counts.values()))
json.dump(pools,open("pools.json","w"))

# --- top-ups ---------------------------------------------------------------
pools["join"]+= [m for m in [
"wait whats happening","yo I just woke up to this","is this the storm from the news","clicked so fast","oh it's THIS stream",
"back again for another chase","hi chat hi chaser","the notification said someone's in a hurricane","glad I didn't miss it",
"pulled up","my roommate is watching too","just landed here","streaming this on the big tv","hello from the break room",
"who let this person chase hurricanes","found you through a clip","everyone at my party is watching now","first storm stream I've seen",
"am I too late","good evening chat","morning from the other side of the world","made popcorn and joined",
] if m.lower() not in seen]
pools["tip"]+= ["for the umbrella you'll never use","rain jacket fund","for the van wash","stream fuel","emergency snacks",
"keep chasing","nice shot","for the next money shot","sending love","tiny tip big respect","from the night shift","bless the van"]
pools["ending"]+= [m for m in ["that's a wrap","storm's packing up","we survived the chase","ears still ringing","wind's barely blowing now",
"the eye moved on","drying off time?","you earned some sleep","incredible from start to finish","see you next storm"] if m.lower() not in seen]
pools["rain"]+= [m for m in ["the rain is relentless","cars are pulling over everywhere","rain jacket is useless now","every street is a canal",
"you sound like you're in a car wash","the drops are bouncing off the road"] if m.lower() not in seen]

PLACES=["Vice City","the Leonida Keys","Grassrivers","Port Gellhorn","Ambrosia","Mount Kalaga","Vice Beach","Little Cuba","Southside",
"Midtown","Downtown","South Beach","the airport","the causeway","the swamp road","the docks","the marina","the boardwalk",
"the keys bridge","the trailer park","the highway","the glades","the pier","the beach","the boat ramp","the canal","the strip mall",
"the motel by the highway","the gas station","the old lighthouse","the mangroves","the citrus farms","the fishing camp"]

HANDCRAFTED=[
# locals / Leonida flavour
"vicecitylocal","keysgirl","gatorbait99","swamp_dad","mangrove_mike","palmtree_pete","beachbum305","neonnights","sunset_sam",
"causeway_carl","flamingo_fran","conchshellkid","citrusqueen","airboat_al","lighthouse_lou","boardwalk_bea","marina_mo","tidepool_tina",
"grassrivers_ranger","kalaga_hiker","gellhorn_guy","ambrosia_ash","littlecuba_lu","southbeach_sofi","midtown_marco","keysbridge_kay",
"humidity_hank","sandflea","pelican_pat","manatee_mel","ibis_ivy","heron_hal","osprey_oz","seagull_steve","crab_shack_cal",
"shrimpboat_sal","fishcamp_fred","bait_and_tackle","coconut_carla","key_lime_kev","hurricane_hattie","stormshutter_stu",
# weather nerds
"barometer_ben","radar_rita","isobar_ian","dewpoint_dee","cumulus_cam","nimbus_nate","stratus_sue","anvil_andy","shear_shelby",
"vortex_vic","eyewall_eddie","pressure_drop","spaghetti_models","cone_of_doom","wx_nerd_88","stormtrack_tom","doppler_dan",
"mesocyclone_max","lightning_lena","thunder_theo","rainband_rob","landfall_lucy","outflow_olly","squall_line","gust_front_gabe",
"cloudspotter","wetbulb_wes","heat_index_hal","the_forecast_guy","model_run_mel","category_cat","saffir_sam","wx_watcher",
# gamers
"xX_stormlord_Xx","noscope_nimbus","lagspike_lou","speedrun_steve","gg_gator","pixel_palms","controller_chris","afk_andy",
"respawn_rae","clutch_carter","headshot_hurricane","loot_goblin_lia","quickscope_quinn","tryhard_tess","noob_neptune","pog_pelican",
"frame_drop_fred","button_masher","ranked_rain","lowping_lisa","main_character_mo","sidequest_sid","boss_fight_bo","save_point_sal",
# retirees
"grandpa_gus","nana_in_naples","retired_ron","condo_carol","bingo_betty","early_bird_ed","shuffleboard_sue","golfcart_gary",
"bridge_club_barb","porch_rocker","canasta_queen","snowbird_stan","cruise_ship_cathy","pickleball_pete","gramma_jo","papa_hector",
# students
"study_break_sara","dorm_life_dev","finals_week_fin","ramen_ronnie","lecture_skipper","campus_cat","thesis_theo","lab_rat_lee",
"cramming_cass","group_project_gil","bio_major_bri","intern_ian","library_lurker","night_owl_noa","coffee_and_clouds","physics_phil",
# truckers / workers
"big_rig_ray","diesel_dave","cb_radio_rick","longhaul_lana","night_shift_nick","forklift_frank","linemen_lyle","roofer_rudy",
"tow_truck_tim","delivery_dee","cabbie_kofi","dock_worker_dex","welder_wanda","pipe_fitter_paz","mechanic_mia","utility_ursula",
# boaters / fishing
"boat_life_bev","captain_kip","first_mate_fay","reel_em_in_rex","tarpon_tom","snook_shooter","bonefish_bill","sailor_sky",
"anchor_annie","bilge_pump_bo","dockhand_dan","jetski_jess","fishing_fiona","marlin_mark","grouper_greg","snapper_sue",
# gator jokes
"gator_aid","later_gator","crocodile_rock_not","gatorgator","notagator","gator_in_my_pool","alligator_al","gatorbro",
"see_ya_gator","chompers","gator_whisperer","swamp_lizard","toothy_tony","bayou_boss","gatorade_guy","lil_gator",
# influencers
"vibes_only_val","its_jade_daily","glowup_gia","ringlight_rae","hashtag_hana","daily_vlog_dom","brand_deal_bri","aesthetic_ally",
"sunset_selfies","outfit_check_oli","sponsored_sky","clout_chaser","linkinbio_lex","trendy_tara","vlog_vince","reel_queen",
# misc personalities
"just_a_guy","random_viewer","lurker_lyn","chat_mod_maybe","quiet_quincy","caps_lock_carl","typo_tyler","emoji_less_em",
"overthinker","worried_mom","proud_dad","anxious_ant","calm_cal","hype_man_hal","doom_scroller","night_snacker",
"couch_potato","popcorn_pam","blanket_burrito","cozy_kai","tea_and_thunder","rain_lover","storm_baby","thunder_buddy",
"windy_wendy","drizzle_drew","puddle_jumper","soggy_sock","wet_dog_walt","umbrella_ella","raincoat_rae","galoshes_gil",
"cloud9_clara","sky_watcher_sol","sunbeam_sunny","moonlit_mara","starry_stella","comet_cole","aurora_ari","eclipse_eli",
"palm_reader","coconut_crab","sea_salt_sal","beach_glass","seashell_sid","salty_sailor","wave_rider","surf_check",
"bodyboard_bo","sunburnt_sean","flip_flop_fae","sandcastle_sky","tan_lines","beach_towel","cooler_kyle","lifeguard_luz",
"keys_cowboy","swamp_cowgirl","airboat_ace","everglade_eve","sawgrass_sam","cypress_cy","lily_pad_lou","frog_chorus",
"mosquito_magnet","bug_spray_bob","humid_hugo","sweaty_steph","ac_broke_again","fan_on_high","ice_pop_izzy","no_ac_nate",
"vice_vibes","neon_drive","pastel_suit","speedboat_sid","sunset_strip","palm_shadow","ocean_drive_od","pink_flamingo",
]
PREFIX=["vice","gator","leonida","keys","swamp","storm","palm","neon","bayou","hurri","tide","glades","ocean","sunset","mangrove",
"thunder","lightning","rain","cloud","wind","gust","squall","cyclone","radar","doppler","pelican","flamingo","manatee","heron","ibis",
"conch","citrus","coconut","salty","sandy","sunny","humid","muggy","stormy","soggy","breezy","misty","foggy","drizzle","monsoon",
"beach","marina","dock","reef","coral","shell","wave","surf","tarpon","snook","grouper","marlin","airboat","jetski","boardwalk",
"causeway","lighthouse","porch","condo","trailer","pickup","diesel","bigrig","nightshift","dayshift","weather","forecast","barometer",
"isobar","anvil","eyewall","outer","rainband","landfall","pixel","retro","turbo","mega","lil","big","old","young","papa","mama"]
SUFFIX=["chaser","rat","queen","dad","boi","_fan","guy","girl","wx","watcher","lord","kid","head","vibes","junkie","nerd","fanatic",
"enjoyer","hunter","rider","runner","walker","sitter","lurker","gang","crew","club","life","mode","moment","energy","main","stan",
"bro","sis","mom","pops","gramps","nana","unc","auntie","cuz","pal","buddy","homie","boss","captain","chief","ranger","scout",
"pilot","driver","trucker","fisher","boater","surfer","diver","sailor","swimmer","sleeper","snacker","gamer","player","streamer",
"viewer","fan_01","_live","_tv","_wx","_irl","_official","_real","_og","_jr","_sr","_xo","_lol","_hq","_fl","_vc","_305","_99","_x2"]
NUMS=["","","","","305","786","99","88","07","22","23","24","2k","x2","_wx","123","69x","1","2","3","4","5","7","11","13","21","42","77","101","404"]

hc=[]; hs=set()
for n in HANDCRAFTED:
    if n.lower() not in hs: hs.add(n.lower()); hc.append(n)
PREFIX=list(dict.fromkeys(PREFIX)); SUFFIX=list(dict.fromkeys(SUFFIX)); NUMS=NUMS
counts={k:len(v) for k,v in pools.items()}
print(counts,"total",sum(counts.values()))
print("handcrafted",len(hc),"prefix",len(PREFIX),"suffix",len(SUFFIX),"combos ~",len(PREFIX)*len(SUFFIX)*len(set(NUMS))+len(hc))
json.dump({"pools":pools,"places":PLACES,"names":hc,"prefix":PREFIX,"suffix":SUFFIX,"nums":NUMS},open("all.json","w"))

# remove a couple of names that reference real brands / songs, add more
hc=[n for n in hc if n not in ("crocodile_rock_not","gatorade_guy")]
MORE=["storm_scout_sky","wet_wipers","rainy_day_ray","the_real_wx","gust_buster","cloud_bro","radar_rat","eye_of_the_ian",
"breezy_bree","hailstone_hal","flash_flood_flo","waterlogged","storm_drain_stan","puddle_pirate","thunderclap_tia","zap_zane",
"bolt_boy","static_stella","ozone_ozzie","petrichor_pia","rumble_rex","downpour_dot","torrent_tara","deluge_dex",
"sea_breeze_sly","trade_winds_tw","offshore_owen","onshore_ona","high_tide_hugh","low_tide_lia","king_tide_ken","riptide_ria",
"keys_ferry_kim","swing_bridge_sb","drawbridge_dee","toll_road_tod","turnpike_terry","exit_twelve","mile_marker_mo","rest_stop_rae",
"bodega_cat","cafecito_cris","pastelito_pat","croqueta_king","guava_gal","plantain_pal","mango_mo","sugarcane_sue",
"lizard_on_my_wall","anole_andy","iguana_iggy","palmetto_bug","heron_hustle","egret_eve","spoonbill_sal","osprey_nest"]
for n in MORE:
    if n.lower() not in hs: hs.add(n.lower()); hc.append(n)
print("handcrafted now",len(hc))

# ---- emit Luau ---------------------------------------------------------------
def q(s):
    s=s.replace("\\","\\\\").replace('"','\\"')
    assert all(32<=ord(ch)<127 for ch in s), s
    return '"'+s+'"'
def arr(lst, per_line=6):
    lines=[]
    for i in range(0,len(lst),per_line):
        lines.append("        "+", ".join(q(x) for x in lst[i:i+per_line])+",")
    return "{\n"+"\n".join(lines)+"\n    }"
L=[]
L.append("""--!strict
-- storm_chat.luau: chat content for the Storm Chaser mod's Snapmatic LIVE stream.
-- Loaded by storm_chaser.luau with require("storm_chat"). Generated; all text is
-- original. Messages may hold placeholders that fill() replaces:
--   {dist}    distance to the storm centre, e.g. "96 m"
--   {viewers} viewer count text, e.g. "48.3K"
--   {zone}    zone as a phrase, e.g. "the eye wall"
--   {place}   a Leonida location (from places)
--   {user}    another chatter's name
-- Pools: calm, rain, core, eye, shot, dash, foot, debris, join, tip, ending.
-- tip holds notes added after a tip ("" = no note).

local Chat = {}
""")
L.append("Chat.pools = {")
for k,v in pools.items():
    L.append("    "+k+" = "+arr(v)+",")
L.append("}\n")
L.append("Chat.places = "+arr(PLACES).replace("\n    }","\n}")+"\n")
L.append("Chat.names = "+arr(hc).replace("\n    }","\n}")+"\n")
L.append("Chat.prefix = "+arr(PREFIX,10).replace("\n    }","\n}")+"\n")
L.append("Chat.suffix = "+arr(SUFFIX,10).replace("\n    }","\n}")+"\n")
L.append("Chat.nums = "+arr(NUMS,10).replace("\n    }","\n}")+"\n")
L.append('''-- Replaces {key} placeholders with ctx[key]; unknown keys are left as they are.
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

-- A chatter's name: about 40% handcrafted, the rest built from parts
-- (prefix .. suffix .. number), many thousands of combinations.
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
''')
src="\n".join(L)
open("scripts/lib/storm_chat.luau","w").write(src)
import os
print("bytes",len(src.encode()), "braces", src.count("{")-src.count("}"))
