extends RefCounted

# The runners, the gear that they can take along, and the own choice of both. Who
# goes with what is agreed on in crew.gd.

enum Item { EMPTY, WINCH, MASK, DECK, SCOUT, SHIELD, LURE, SENSE, ASTRAL, MEDKIT, SMOKE, CHARGE, PICKS, DARTS, SCANNER, KAMIKAZE }
const BUNDLE := -1 # A set of clothes in the bag, see wardrobe.gd.
const QUIET := ["Impulspistole","Schallgedämpfte Pistole"] # Everybody carries one of them,
const LOUD := ["Sturmgewehr","Sturmkanone"] # and one of these. The big one is only for Bastion.
const Balance = preload("res://balance.gd")
const Size = preload("res://size.gd")
const GEAR := ["Leer","Seilwinde","Tarnmaske","Cyberdeck","Mikrodrohne","Schutzfeld","Locksender","Gefahrensinn","Astralsicht","Medkit","Rauchgranate","Sprengladung","Einbruchswerkzeug","Betäubungspfeile","Irisscanner","Kamikaze"]
const TIPS := [
	"Kein Gegenstand. Alle regulären Wege bleiben offen.",
	"Hängt in {s} s ein Seil für alle ein: an Glaspyramide, Wintergartenluke, Sky-Terrasse oder im Treppenhaus.",
	"{s} s schwerer erkennbar. Kameras bleiben aktiv.",
	"Gerät, Drohne oder Dr. Venns Tablet anvisieren und mit E eingreifen. Drohnen lassen sich blenden und abschalten.",
	"Mit WASD und Blickrichtung {s} s erkunden. Erneut drücken für Rückkehr.",
	"Schützt die Crew im Umkreis von {shield} m für {s} s vor Drohnen und Eingreifteam.",
	"Lenkt Kade und die Bürowache {s} s ab. Drohnen und Eingreifteam kommen und sehen nach.",
	"Zeigt {s} s lang Wachen, Drohnen, Kameras und aktive Lichtschranken.",
	"Zeigt {s} s lang Auren und den Watcher. Vorsicht vor der Manabarriere.",
	"Versorgt sofort: Partner, verletzte Gäste oder dich selbst. Hilft auch am Boden.",
	"Fliegt in Blickrichtung. Die Wolke nimmt Wachen, Kameras und Drohnen {s} s die Sicht.",
	"Eine je Run, zündet nach {fuse} s. Öffnet jede Tür, auch den Tresor. Löst den Lockdown aus.",
	"Knackt in {s} s lautlos ein Schloss: Leiterschacht, Arbeitszimmer, Suite oder Sensorzentrale.",
	"{darts} Schuss, lautlos, bis {dart} m. Eine Wache schläft {sleep} s, Kade nur {chief} s. Dr. Venn kostet 1 Nuyen.",
	"Kopiert in {s} s Dr. Venns Iris, solange sie abgelenkt ist oder schläft. Der zweite Faktor für die ganze Crew.",
	"Zwei Dosen. Im Glas eines Gastes: Nach {fall} s schlägt er um sich. Selbst genommen: {s} s unaufhaltbar, danach erschöpft."
]
# What only this runner can do, see talents.gd. It needs no gear.
const TALENTS := ["","Charme","Rollentausch","Fehlalarm","Übernahme","Einschüchtern","Chaos","Adeptensinne","Schleier"]
const SKILLS := ["",
	"Eine Wache vergisst, was sie gesehen hat, Alert −1. Dr. Venn und Kade bleiben {charm} s im Gespräch.",
	"Zieht sich ungesehen in einer Sekunde um, überall. Gesucht wird weiter die alte Kleidung.",
	"Am Sicherheitsterminal Alert −1. Schaltet Drohnen ab, auch während sie einen Vorfall prüfen.",
	"Steuert eine Drohne {ride} s, schießt mit ihr oder meldet „Alles in Ordnung“, Alert −1.",
	"Menschen im Umkreis von {scare} m sehen {awe} s weg. Eine frische Meldung wird zurückgezogen.",
	"Champagnerturm, Buffet oder Verstärker: Alle im Umkreis sehen {mess} s dorthin. Kein Alert.",
	"Zeigt {sense} s Menschen, Drohnen und ihre Blicke durch Wände. Schritte sind lautlos.",
	"Eine Person der Crew wirkt {veil} s wie Personal, auch mit Koffer. Auf 110 spürt der Wächter Magie."
]
# Number 0 is somebody without a face of their own, only the tests play as one.
const NAMES := ["Runner","Velvet","Chamäleon","Kessel","Zephyr","Bastion","Fizz","Stille","Ravn"]
const ROLES := ["Ohne Fach","Face","Täuschung","Decker","Rigger","Schutz","Ablenkung","Adept","Magie"]
const FOLK := ["Mensch","Elf","Mensch","Zwerg","Mensch","Troll","Ork","Mensch","Ork"]
const LINES := ["",
	"Bringt Menschen ins Gespräch und verschafft der Crew Gehör, auch wenn niemand sie erwartet.",
	"Schlüpft in fremde Rollen und wirkt auch dort selbstverständlich, wo sonst niemand hineinkommt.",
	"Erkennt vernetzte Geräte und findet jede digitale Spur. Kommt näher heran und findet leicht Deckung.",
	"Steuert Fahrzeuge und Drohnen, erkundet die Umgebung und bringt die Crew sicher zurück.",
	"Erkennt Gefahren früh und schützt das Team. Schaut über vieles hinweg, findet aber schwerer Deckung.",
	"Klettert, improvisiert und lenkt alle Blicke auf sich, wenn die Crew einen freien Augenblick braucht.",
	"Spürt kleinste Veränderungen und bewegt sich mit übermenschlicher Präzision.",
	"Liest Auren und erkennt magische Spuren. Weiß noch aus dem Konzern, wie Magie den Sicherheitsdienst stützt."
]
const PAIRS := [[0,0],[14,2],[2,6],[3,7],[4,3],[5,9],[1,15],[13,12],[8,7]]
# Every runner has two bodies, and keeps the one that somebody chose last. One bit
# each, set for the second. This is how they are until then.
const TYPES := ["","Typ 1","Typ 2"]
const BORN := 1+4+8+64
const SIDEARM := 1<<8 # Behind the bodies: the silenced pistol instead of the pulse.
const ARMED := 4 # The same next to a single body, see build().

var preset := 0
var types := BORN
var pair := [0,0] # On the keys Q and C.

static func tip(item: int) -> String:
	return TIPS[item].format({s=Balance.say(Balance.gear_lasts[item]),shield=Size.felt(Balance.gear_shield),fuse=Balance.say(Balance.charge_delay),
		darts=Balance.dart_count,dart=Size.felt(Balance.dart_range),sleep=Balance.say(Balance.dart_sleep),chief=Balance.say(Balance.dart_chief),fall=Balance.say(Balance.rage_after)})

static func skill(role: int) -> String:
	return SKILLS[role].format({charm=Balance.say(Balance.charm_time),ride=Balance.say(Balance.deck_ride),scare=Size.felt(Balance.scare_range),awe=Balance.say(Balance.scare_time),
		mess=Balance.say(Balance.chaos_time),sense=Balance.say(Balance.sense_time),veil=Balance.say(Balance.veil_time)})

# Everybody takes along whatever they like, but nothing twice.
static func valid(role: int,a: int,b: int) -> bool:
	return role>=0 and role<NAMES.size() and a>=0 and a<GEAR.size() and b>=0 and b<GEAR.size() and (a==0 or a!=b)

static func heavy(a: int,b: int) -> bool:
	return Balance.gear_mass[a]+Balance.gear_mass[b]>2

# Every runner suggests a pair of their own.
func choose(role: int):
	preset = role
	pair = PAIRS[role].duplicate()

func custom(item: int,slot: int):
	pair[slot] = item
	if item!=0 and pair[1-slot]==item:
		pair[1-slot] = 0

func selection() -> Vector3i:
	return Vector3i(preset,pair[0],pair[1])

static func loud(role: int) -> String:
	return LOUD[int(role==5)]

# 1 or 2. Somebody without a face has only one body.
static func form_of(role: int,all: int) -> int:
	return 1+(all>>(role-1)&1) if role>0 else 1

# Body and pistol in one number, for the host.
static func build_of(role: int,all: int) -> int:
	return form_of(role,all)+(ARMED if all&SIDEARM else 0)

func form() -> int:
	return form_of(preset,types)

func build() -> int:
	return build_of(preset,types)

func side() -> int:
	return int(types&SIDEARM!=0)

# Pulse or silenced pistol.
func arm(side: int):
	types = types|SIDEARM if side==1 else types&~SIDEARM

func become(which: int):
	if preset>0:
		var bit := 1<<(preset-1)
		types = types|bit if which==2 else types&~bit
