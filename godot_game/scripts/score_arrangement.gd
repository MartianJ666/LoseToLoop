extends RefCounted
## Composer v3: retain piano accompaniment through theme/intro returns in every state.
const SEGMENTS={"intro1":"Intro1","intro2":"Intro2","intro3":"Intro3","theme1":"Theme1","theme2":"Theme2","theme3":"Theme3","bridge1":"Bridge1","bridge2":"Bridge2"}
const MELODIES=["Piano_MainMelody","Rhodes_MainMelody","Strings_MainMelody","ToyPiano_MainMelody"]
const THEME_ROLES=["Piano_Accompaniment","Piano_MainMelody","Rhodes_MainMelody","Strings_MainMelody","ToyPiano_MainMelody","Rhodes_Accompaniment","Rhodes_Chords","Strings_Sustain","Strings_Pizzicato","Kalimba_Arpeggio","Guitar_Arpeggio","Celesta_Accent"]
const STATES={
	"S00":{"Piano_Accompaniment":.85,"Piano_MainMelody":1.0},
	"S01":{"Piano_Accompaniment":1.0},
	"S02":{"Piano_Accompaniment":.85,"Piano_MainMelody":1.0,"Strings_Sustain":.65},
	"S03":{"Piano_Accompaniment":.65,"Piano_MainMelody":1.0,"Kalimba_Arpeggio":.70},
	"S04":{"Piano_Accompaniment":.75,"ToyPiano_MainMelody":.90,"Celesta_Accent":.65},
	"S05":{"Piano_Accompaniment":.80,"Strings_MainMelody":.95,"Strings_Sustain":.60},
	"S06":{"Piano_Accompaniment":.75,"Rhodes_MainMelody":.70,"Rhodes_Chords":.45},
	"S07":{"Piano_Accompaniment":.65,"Piano_MainMelody":1.0,"Guitar_Arpeggio":.75},
	"S08":{"Piano_Accompaniment":.65,"Piano_MainMelody":1.0,"Strings_Pizzicato":.65},
	"S09":{"Piano_Accompaniment":.80,"Piano_MainMelody":1.0,"Strings_Sustain":.65,"Celesta_Accent":.60},
	"S10":{"Piano_Accompaniment":.65,"Rhodes_Accompaniment":.70,"Piano_MainMelody":1.0,"Celesta_Accent":.60},
	"S11":{"Piano_Accompaniment":.65,"Rhodes_Accompaniment":.70,"ToyPiano_MainMelody":.90,"Rhodes_Chords":.45},
	"S12":{"Piano_Accompaniment":.60,"Strings_MainMelody":.90,"Strings_Sustain":.55,"Kalimba_Arpeggio":.60,"Celesta_Accent":.50},
	"S13":{"Piano_Accompaniment":.65,"ToyPiano_MainMelody":.90,"Kalimba_Arpeggio":.85},
	"S14":{"Piano_Accompaniment":.65,"ToyPiano_MainMelody":.90,"Kalimba_Arpeggio":.85,"Strings_Sustain":.70},
	"S15":{"Piano_Accompaniment":.80,"Piano_MainMelody":.85,"ToyPiano_MainMelody":.50},
	"S16":{"Piano_Accompaniment":.65,"Piano_MainMelody":1.0,"Kalimba_Arpeggio":.85,"Strings_Sustain":.55},
	"S17":{"Piano_Accompaniment":.65,"Guitar_Arpeggio":.85,"ToyPiano_MainMelody":.90,"Strings_Sustain":.55},
	"S18":{"Piano_Accompaniment":.65,"Strings_MainMelody":.95,"Kalimba_Arpeggio":.80,"Strings_Sustain":.50},
	"S19":{"Piano_Accompaniment":.75,"Rhodes_MainMelody":.65,"ToyPiano_MainMelody":.45}
}

static func roles(segment: String) -> Array:
	if segment in ["theme1","theme3"]: return THEME_ROLES
	if segment=="theme2": return ["Piano_Accompaniment","Piano_MainMelody","Kalimba_MainMelody"]
	return ["Piano_Accompaniment"] if SEGMENTS.has(segment) else []

static func path(segment: String, role: String) -> String:
	return "res://assets/audio/pcm/score/"+SEGMENTS[segment]+"/"+role+".wav"

static func weights(segment: String, state: String) -> Dictionary:
	if segment in ["theme1","theme3"]: return STATES.get(state,STATES.S00)
	if segment=="theme2":
		return {"Piano_Accompaniment":.85,"Kalimba_MainMelody" if state in ["S04","S11","S13","S14","S17"] else "Piano_MainMelody":1.0}
	return {"Piano_Accompaniment":1.0}

static func envelope(segment: String, role: String, age: float) -> float:
	var cycle=36.0 if segment in ["theme1","theme3"] else 18.0
	var extra=2.25 if segment in ["theme1","theme3"] and role in MELODIES else 0.0
	return pow(clampf(1.0-(age-cycle-extra)/7.0,0.0,1.0),2.0)

static func narrative(view: String, model: RefCounted) -> bool:
	if view in ["room","parcel","cabinet","shelf","photo","letter","ledger","bell","file","ending"]: return true
	if view=="climax": return model.climax.stage in ["choose","resolved"]
	if view=="overload": return model.overload.stage in ["arrival","contents","seal","waiting"]
	if view=="door": return model.door.stage in ["return","parcel","recognition","door"]
	return false

static func choose(view: String, model: RefCounted) -> String:
	match view:
		"intro","parcel","letter","ledger": return "S01"
		"room": return "S14" if model.has("story_complete") else "S02" if model.has("returned") else "S00" if model.has("parcel") else "S01"
		"photo": return "S13"
		"cabinet": return "S06"
		"shelf": return "S03"
		"bell": return "S04"
		"file","ending": return "S14"
		"climax": return "S14" if model.climax.stage=="resolved" else "S13"
		"overload": return "S14" if model.overload.stage in ["seal","waiting"] else "S13"
		"door": return "S14" if model.door.stage in ["recognition","door","outside","end"] else "S05"
	return "S00"
