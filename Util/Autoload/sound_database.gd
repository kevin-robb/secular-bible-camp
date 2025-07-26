extends Node
## Main databse to load audio for background noise, soundscapes, jingles, etc
class_name SoundDB

## todo move effects here?
const COLLECTGEM = preload("res://Sound/collectgem.mp3")


## Short jingle to play when it becomes day
const JINGLE_DAY_START: AudioStream = COLLECTGEM
## Short jingle to play when it becomes night
const JINGLE_NIGHT_START: AudioStream = COLLECTGEM
## When it's daytime, a soundscape will be randomly chosen from this list.
const SOUNDSCAPES_DAY: Array[AudioStream] = [
	WIZARDS_AND_WASTES_OST.MORNING_BELLS
]
## When it's nighttime, a soundscape will be randomly chosen from this list.
const SOUNDSCAPES_NIGHT: Array[AudioStream] = [
	WIZARDS_AND_WASTES_OST.SONG_FOR_THE_STARS
]

class WEATHER:
	## When it's raining, a soundscape will be randomly chosen from this list.
	const SOUNDSCAPES_RAIN: Array[AudioStream] = [
		preload("res://Sound/Background/rain-01.mp3"),
		preload("res://Sound/Background/rain-02.mp3"),
		preload("res://Sound/Background/rain-03.mp3"),
		preload("res://Sound/Background/rain-06.mp3"),
		preload("res://Sound/Background/rain-07.mp3"),
	]
	
	func random_rain() -> AudioStream:
		return SOUNDSCAPES_RAIN.pick_random()

class WIZARDS_AND_WASTES_OST:
	const EINBERG_LOOP = preload("res://Sound/TheWizardsAndTheWastesOST/Einberg Loop.wav")
	const GRADUATION = preload("res://Sound/TheWizardsAndTheWastesOST/Graduation.wav")
	const INSIGHT = preload("res://Sound/TheWizardsAndTheWastesOST/Insight.wav")
	const MORNING_BELLS = preload("res://Sound/TheWizardsAndTheWastesOST/Morning Bells.wav")
	const OCEAN_WAVES = preload("res://Sound/TheWizardsAndTheWastesOST/Ocean Waves.wav")
	const REQUIEM_IN_A_SECRET_KEY = preload("res://Sound/TheWizardsAndTheWastesOST/Requiem in a Secret Key.wav")
	const SONG_FOR_THE_STARS = preload("res://Sound/TheWizardsAndTheWastesOST/Song for the Stars.wav")
	const STREET_CHURCH_LOOP = preload("res://Sound/TheWizardsAndTheWastesOST/Street Church Loop.wav")
	const THE_MONSTER_APPROACHES = preload("res://Sound/TheWizardsAndTheWastesOST/The Monster Approaches.wav")
	const YOU_MIND_IS_A_LABYRINTH = preload("res://Sound/TheWizardsAndTheWastesOST/You Mind is a Labyrinth.wav")
	const YOUR_ONE_DAY_OFF = preload("res://Sound/TheWizardsAndTheWastesOST/Your One Day Off.wav")
