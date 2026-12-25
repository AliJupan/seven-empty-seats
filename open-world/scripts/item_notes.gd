class_name ItemNotes
## Pictures and a few words about each item, for the backpack.

const ABOUT := {
	"beans": "A full meal, cold or not.",
	"soup": "Good food that keeps for years.",
	"bread": "Hard as wood, but it is food.",
	"chocolate": "A small bite for the road.",
	"roast": "Hot meat from the fire.",
	"fried_fish": "Smells of better days.",
	"baked": "Hot, and good for cold hands.",
	"potato": "Bake it by a fire, or plant it in a potato bed.",
	"meat": "Roast it by a fire before you eat it.",
	"fish": "Fry it by a fire before you eat it.",
	"bandage": "Closes wounds and cleans a bite.",
	"medkit": "Heals almost everything, sickness too.",
	"medicine": "Against fever.",
	"splint": "Holds a broken leg, so that you can run again.",
	"hat": "Your own. Without it the cold comes a little faster.",
	"shirt": "Your own. Without it the cold comes much faster.",
	"jeans": "Your own. Without them the cold comes much faster.",
	"boots": "Your own. Without them the cold comes faster.",
	"clothes": "Keeps you warm. You can wear three layers: jacket, then trousers and gloves, then a scarf.",
	"armor": "Bites and blows hurt less.",
	"rucksack": "Room for ten more things than your pockets.",
	"pack": "Room for eighteen more things than your pockets.",
	"coat": "Thick wool. You get cold more slowly.",
	"pick": "Slow, but it hits very hard. Breaks rock and ore quickly.",
	"axe": "Hits up to two at once, and fells trees quickly.",
	"hammer": "Take it in your hand and press R to build. Boards need one as well. Good for a blow, too.",
	"knife": "Very quick and hardly tiring, but you must stand close.",
	"machete": "A long blade. Two cuts put a zombie down.",
	"bat": "A wide swing for up to three at once.",
	"sledge": "Very slow. One blow puts a zombie down and throws others over. Breaks rock and cars, too.",
	"spear": "Keeps them at a distance, and strikes through gaps.",
	"torch": "Light that keeps wolves away. G holds it in the left hand, beside a weapon for one hand.",
	"bow": "Kills quietly from far away. Needs arrows.",
	"arrow": "For the bow. Pick them up again after a shot.",
	"pistol": "Very strong, and everyone around hears it.",
	"rounds": "For the pistol.",
	"wood": "Burns in stoves and campfires. Saw it into planks.",
	"cloth": "For bandages, clothes and torches.",
	"nails": "For everything that you build.",
	"planks": "For walls, and for boards over windows and doors.",
	"stone": "For a campfire, a hammer or an axe.",
	"iron": "Melt it by a fire into nails and plates.",
	"plate": "Makes a boarded window or a gate much stronger.",
	"hide": "Cut it into cloth.",
	"old_radio": "Might work again with a battery and some nails.",
	"radio": "Listen for news of supply drops and storms.",
	"battery": "For the car, or for a radio.",
	"wheel": "The car needs it.",
	"fuel": "For the tank of the car.",
	"ram": "Mount it on the car, and it pushes zombies aside.",
	"big_tank": "Mount it on the car to drive further.",
	"chains": "Mount them on the car for grip on snow.",
	"muffler": "Mount it on the car to drive more quietly.",
	"spikes": "Hurts everyone that walks over it.",
	"chest": "Room for things that you don't want to carry.",
	"snare": "Catches rabbits while you are away.",
	"rod": "For fishing through a hole in the ice.",
	"door": "Closes an empty doorway.",
	"campfire": "Warmth and cooking anywhere.",
	"wall": "Keeps them out for a while.",
	"slit": "A wall through which you can stab and shoot.",
	"gate": "A wall that opens for you.",
	"lure": "Rings loudly and draws them away.",
	"lamp": "Lights the yard for three nights.",
	"roof": "Rests on walls and keeps the cold out.",
	"bed": "Sleep here, and wake here.",
	"planter": "Grows potatoes in the cold.",
}

static var _pictures := {}


static func picture(id: String) -> Texture2D:
	if not _pictures.has(id):
		var sheet: Texture2D = load("res://assets/icons.res")
		var number: int = (sheet.get_meta("ids") as Array).find(id)
		var each := sheet.get_width() / 10.0
		var out := AtlasTexture.new()
		out.atlas = sheet
		out.region = Rect2(number % 10 * each, number / 10 * each, each, each)
		_pictures[id] = out
	return _pictures[id]
