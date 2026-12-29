extends RefCounted

# Who rents the storeys between the gala and the garage. All names are made up.
# The kind decides what falls through the gap of the door and what is heard.
const STREET := -444
const GARAGE := -480
const VACANT := -180 # Storey 66, the only one of them that opens.
# Colour of the light in the gap, loop behind the door and its loudness.
const KINDS := {
	office=["cfe2ff","behind_office",-15.0],
	home=["ffc98a","behind_home",-13.0],
	club=["ff4fa8","behind_club",-9.0],
	studio=["ff5a4d","behind_club",-15.0],
	lab=["8dffd0","behind_lab",-13.0],
	farm=["d77bff","behind_lab",-19.0],
	server=["6fb7ff","air_server",-17.0],
	shop=["ffb45c","behind_shop",-13.0],
	plant=["ffa24a","air_vent",-13.0],
	kitchen=["ffd7a0","air_kitchen",-17.0],
	store=["9fb0c4","air_vent",-23.0],
	ward=["a07bff","behind_ward",-12.0],
	garage=["c8d4e0","air_garage",-15.0],
	empty=["","air_wind",-24.0]
}
# Highest and lowest storey, both lines of the plate, kind, and what somebody
# notices who tries the handle.
const LIST := [
	[109,109,"Vesperline","Lager der Sammlung","store","Dreifach verriegelt. Hier lagert, was nicht gezeigt wird."],
	[108,107,"Meridian Spire","Haustechnik","plant","Nur für die Haustechnik. Dahinter laufen Pumpen."],
	[106,103,"Eisvogel","Privatresidenzen","home","Verriegelt. Drinnen läuft ein Trideo."],
	[102,100,"Corviant","Rückversicherung","office","Verriegelt. Jemand verhandelt laut über eine Schadenssumme."],
	[99,97,"Thornwick & Vale","Kanzlei","office","Verriegelt. Ein Aufkleber droht mit einer Klage."],
	[96,96,"Zobel","Nur für Mitglieder","club","Der Bass drückt gegen die Tür. Von innen verriegelt."],
	[95,92,"Mykolith","Biotechnik","lab","Eine Schleuse. Etwas zischt, dann piept es zweimal."],
	[91,90,"Klinik Dr. Amsel","Termine nach Absprache","lab","Verriegelt. Ein Monitor piept ruhig vor sich hin."],
	[89,86,"Quarzkammer","Datenhaus","server","Gekühlt und verriegelt. Tausend Lüfter rauschen."],
	[85,83,"Habicht & Rohde","Drohnenbau","shop","Verriegelt. Ein Prüfstand heult auf und verstummt."],
	[82,79,"Glasgarten","Residenzen","home","Verriegelt. Jemand übt immer wieder denselben Takt."],
	[78,76,"Morrow Nachlass","Verwaltung","office","Verriegelt. Papier raschelt. Echtes Papier."],
	[75,75,"Neun Laternen","Schrein","ward","Räucherwerk zieht durch den Spalt. Die Tür bleibt zu."],
	[74,72,"Grüne Stunde","Ernte rund um die Uhr","farm","Warme, feuchte Luft. Es riecht nach Tomaten."],
	[71,69,"Riegel & Kette","Alarmanlagen","office","Verriegelt. Ausgerechnet hier versucht es niemand zweimal."],
	[68,67,"Leerstand","","empty","Verriegelt. Dahinter pfeift nur der Wind."],
	[66,66,"Zu vermieten","","empty",""],
	[65,64,"Umbau","Betreten verboten","empty","Verriegelt. Eine Plane schlägt gegen die Tür."],
	[63,60,"Lidschlag","Simsinn-Studios","studio","Rotes Licht über der Tür. Drinnen wird gedreht."],
	[59,56,"Chromwerk","Cyberware nach Maß","shop","Verriegelt. Eine Fräse singt durch Chrom."],
	[55,52,"Zwischenstopp","Kapselhotel","home","Verriegelt. Zweihundert Kapseln schnarchen."],
	[51,49,"Nullsumme","Arbitrage","office","Verriegelt. Jemand flucht auf Tokio und legt auf."],
	[48,48,"Kantine 48","Geschlossene Runde","kitchen","Verriegelt. Es riecht nach Soja und Knoblauch."],
	[47,44,"Grauwacke","Statik und Bau","office","Verriegelt. Ein Plotter zeichnet noch."],
	[43,41,"Institut Quint","Angewandte Thaumaturgie","ward","Kreide liegt unter der Tür. Das Licht dahinter atmet."],
	[40,37,"Knoten 37","Umspannwerk","plant","Hochspannung. Die Klinke kribbelt."],
	[36,34,"Rotkehlchen","Kurierdienst","shop","Verriegelt. Pakete rumpeln über Rollen."],
	[33,30,"Abendakademie","Kurse nach Feierabend","office","Verriegelt. Jemand erklärt, wie man verhandelt."],
	[29,26,"Cinder Row","Wohnungen","home","Verriegelt. Drinnen streiten zwei auf Or'zet."],
	[25,25,"Unterdruck","Tanzkeller im 25.","club","Ein Bass wie ein zweiter Herzschlag. Einlass nur vorn."],
	[24,21,"Lohengrin","Personalservice","office","Verriegelt. Ein Anrufbeantworter redet mit dem nächsten."],
	[20,18,"Stadtarchiv","Außenstelle","store","Verriegelt. Es riecht nach Staub und altem Toner."],
	[17,14,"Meridian Spire","Hausverwaltung","office","Verriegelt. Sprechzeiten waren vorgestern."],
	[13,13,"13","","ward","Kein Name auf dem Schild. Die Tür ist warm."],
	[12,9,"Kaufhaus Karat","Vier Etagen","store","Geschlossen. Ein Putzroboter summt vorbei."],
	[8,6,"Eisenlunge","Training und Bodytech","club","Verriegelt. Gewichte fallen im Takt der Musik."],
	[5,3,"Food Deck","Zwölf Küchen","kitchen","Verriegelt. Hinter der Tür zischt eine Grillplatte."],
	[2,1,"Meridian Passage","Läden","store","Geschlossen. Die Schaufenster reden weiter."],
	[-1,-2,"Seifenblase","Wäscherei","shop","Verriegelt. Warme Luft und das Rumpeln der Trommeln."],
	[-3,-3,"Wertstoffe","Sortierung","plant","Verriegelt. Das willst du nicht riechen."],
	[-4,-5,"Wasserwerk","Aufbereitung","plant","Verriegelt. Das Rohr neben der Tür ist eiskalt."],
	[-6,-7,"Erdwärme","Überdruck","plant","Ein Schild warnt vor Überdruck. Die Tür glaubt es."],
	[-8,-8,"Tiefgarage P1","Dauerparker","garage","Gesperrt. Dahinter hallt ein Motor."]
]
static var table := {} # Height of a storey: its entry in the list.

# Number of the storey at this height. EG is 0, below it they are negative.
static func number(level: int) -> int:
	return (level-STREET)/4

static func height(floor_number: int) -> int:
	return STREET+floor_number*4

# As it is written on the walls.
static func title(level: int) -> String:
	if level>4:
		return "DACH"
	if level<=GARAGE:
		return "P2"
	var n := number(level)
	return "EG" if n==0 else (str(n) if n>0 else ("P1" if n==-8 else "U%d"%-n))

# Nothing for the storeys of the gala, the lobby and the garage.
static func at(level: int) -> Array:
	if table.is_empty():
		for entry in LIST:
			for n in range(entry[1],entry[0]+1):
				table[height(n)] = entry
	return table.get(level,[])

static func kind(level: int) -> Array:
	var entry := at(level)
	return KINDS[entry[4]] if not entry.is_empty() else []
