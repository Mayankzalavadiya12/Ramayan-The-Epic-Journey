"""Bal Kand, after Valmiki: the first two chapters of the story. Inside the game
they are numbers 9 and 10. Same form as story_5_6.py."""
from story_5_6 import G, S, M, N, NIGHT, DATA, build

FILM9 = [
 S((0.5,3.1,-36.0),(0.7,3.05,-36.6),(1.4,2.75,-40),(1.4,2.75,-40), N, "On the bank of the Sarayu stood Ayodhya. King Dasharatha ruled it justly, but he had no son.",
   "सरयू के तट पर अयोध्या नगरी थी। राजा दशरथ न्याय से राज करते थे, पर उनकी कोई संतान नहीं थी।", sound="conch", fov=40),
 S((0.0,3.9,-33.0),(0.0,3.6,-33.6),(0,2.4,-39),(0,2.4,-39), N, "He had three queens, Kausalya, Kaikeyi and Sumitra, and one sorrow that grew with every year.",
   "उनकी तीन रानियाँ थीं, कौसल्या, कैकेयी और सुमित्रा। और एक दुःख था, जो हर वर्ष बढ़ता जाता था।", fov=46),
]
BIRTH = [
 S((0.5,3.1,-36.0),(0.7,3.05,-36.6),(1.4,2.75,-40),(1.4,2.75,-40), "King Dasharatha", "Guru Vasishtha, who will guard my people when I am gone? I have no son.",
   "गुरुदेव, मेरे बाद प्रजा की रक्षा कौन करेगा? मेरा कोई पुत्र नहीं है।"),
 S((-0.5,3.1,-36.0),(-0.7,3.05,-36.6),(-1.4,2.75,-40),(-1.4,2.75,-40), "Vasishtha", "Perform the sacred yagna for sons, O king. Let the sage Rishyashringa lead it.",
   "राजन, पुत्रकामेष्टि यज्ञ कीजिए। ऋषि श्रृंग इसे संपन्न कराएँगे।", fov=36),
 S((8,4,-30),(5,3.5,-32),(0,2,-37),(0,3,-37), N, "From the sacred fire rose a shining being, holding a golden bowl of payasam, a gift of the gods.",
   "यज्ञ की अग्नि से एक तेजस्वी पुरुष प्रकट हुए। उनके हाथ में देवताओं का दिया खीर से भरा स्वर्ण पात्र था।", sound="bell", cues=["burst 0,2,-37"]),
 # The camera goes to the cradle of Rama, then draws back to all four.
 S((1.3,3.25,-34.0),(0.8,3.15,-34.7),(0,2.4,-37.7),(0,2.3,-37.6), N, "In the month of Chaitra, on the ninth day, Queen Kausalya gave birth to a son. He was named Rama.",
   "चैत्र मास की नवमी को महारानी कौसल्या ने एक पुत्र को जन्म दिया। उनका नाम राम रखा गया।", sound="conch", fov=46, cues=["hide altar", "show nursery", "move kausalya 0.0,1.34,-38.25", "burst 0,2.9,-37.6"]),
 S((0.0,4.3,-32.6),(0.0,4.0,-33.0),(0,2.0,-38),(0,2.0,-38), N, "Kaikeyi gave birth to Bharata, and Sumitra to the twins, Lakshmana and Shatrughna.",
   "कैकेयी ने भरत को, और सुमित्रा ने जुड़वाँ पुत्रों, लक्ष्मण और शत्रुघ्न को जन्म दिया।", sound="bell", fov=44, cues=["burst -1.8,2.6,-37.3", "burst 1.8,2.6,-37.3"]),
 S((4.5,4.6,-30),(6.5,5.6,-27),(0,2.2,-38),(0,2.4,-38), N, "Conches sounded and lamps were lit. All Ayodhya rejoiced, for its princes had come.",
   "शंख बजे और दीप जले। पूरी अयोध्या आनंद से झूम उठी, उनके राजकुमार आ गए थे।", sound="conch", cues=["burst 0,6,-38", "burst -3,5,-37", "burst 3,5,-37"]),
]
ARRIVAL = [
 S((-0.3,3.3,-41.6),(-0.2,3.15,-40.8),(0,2.7,-37),(0,2.7,-37), "Vishwamitra", "Demons spoil my sacred fire, O king. Give me your eldest son Rama for ten nights.",
   "राजन, राक्षस मेरे यज्ञ को अपवित्र करते हैं। दस रातों के लिए अपने बड़े पुत्र राम को मेरे साथ भेजिए।"),
 S((0.5,3.1,-36.0),(0.7,3.05,-36.6),(1.4,2.75,-40),(1.4,2.75,-40), "King Dasharatha", "He is not yet sixteen! Take me, and my whole army, but not my Rama.",
   "वह अभी सोलह वर्ष का भी नहीं हुआ! मुझे ले चलिए, मेरी पूरी सेना ले चलिए, पर मेरे राम को नहीं।", fov=36),
 S((-0.5,3.1,-36.0),(-0.7,3.05,-36.6),(-1.4,2.75,-40),(-1.4,2.75,-40), "Vasishtha", "Do not fear. With Vishwamitra beside him, no harm can touch your son. Keep your word.",
   "भय मत कीजिए। विश्वामित्र साथ हों, तो आपके पुत्र का कोई कुछ नहीं बिगाड़ सकता। अपना वचन निभाइए।", fov=36),
]
def _show(who, node, kind, first_en, first_hi, watch_en, watch_hi):
    """The rishi explains, then shows the arrow."""
    return [
     S((56.8,2.3,23.2),(57.3,2.2,23.6),(60,1.15,25.5),(60,1.15,25.5), who, first_en, first_hi, fov=40, cues=["turn %s -90" % node], sound="bell"),
     S((55.5,3.6,29.5),(55.0,3.8,30.0),(66,0.6,25.8),(68,0.5,26.4), who, watch_en, watch_hi, cues=["turn %s 90" % node, "shoot %s" % node, "astra %s 60.6,1.5,25.6 70,1.0,27" % kind]),
    ]

def _praise(who, node, first_en, first_hi, next_en, next_hi):
    """Shown after the last target."""
    return [
     S((58,4.6,9),(60,4.2,12),(75,1.6,20),(75,1.6,20), who, first_en, first_hi, sound="conch", cues=["turn %s -90" % node]),
     S((56.8,2.3,23.4),(57.4,2.2,23.8),(60,1.15,25.5),(60,1.15,25.5), who, next_en, next_hi, fov=40),
    ]

LESSON_AGNI = _show("Vasishtha", "vasishtha_agni", "agni",
  "Rama, the Agni arrow is born of fire. Call it with a calm mind, for it burns whatever it touches.", "राम, आग्नेय बाण अग्नि से जन्मा है। इसे शांत मन से पुकारो, क्योंकि यह जिसे छूता है, उसे जला देता है।",
  "Watch me. Draw, hold your breath, and let the arrow carry the flame.", "मुझे देखो। धनुष खींचो, श्वास रोको, और बाण को अग्नि ले जाने दो।")
LESSON_VARUNA = _show("Vamadeva", "vamadeva", "varuna",
  "The Varuna arrow calls the lord of the waters. It is given to cool, and to protect.", "वारुण बाण जल के देवता वरुण को पुकारता है। यह शीतलता और रक्षा के लिए दिया गया है।",
  "See how the sky answers, and the fire sleeps.", "देखो, आकाश कैसे उत्तर देता है, और अग्नि शांत हो जाती है।")
LESSON_VAYU = _show("Jabali", "jabali", "vayu",
  "The Vayu arrow holds the strength of the wind. It can move what no arm can push.", "वायव्य बाण में पवन का बल है। जिसे कोई भुजा न हिला सके, उसे यह हिला देता है।",
  "Aim at the heart of the wheel, and let the wind do the rest.", "चक्र के बीच में निशाना साधो, बाकी काम पवन करेगा।")
PRAISE = {
 "ch9_m06": _praise("Vasishtha", "vasishtha_agni",
  "Splendid, Rama! All three sacred fires are alight, and not one arrow was wasted.", "अद्भुत, राम! तीनों यज्ञ-अग्नि जल उठीं, और एक भी बाण व्यर्थ नहीं गया।",
  "Fire must never burn unchecked. Rishi Vamadeva will now teach you the arrow of the rain.", "अग्नि कभी अनियंत्रित न रहे। अब ऋषि वामदेव तुम्हें वर्षा का बाण सिखाएँगे।"),
 "ch9_m07": _praise("Vamadeva", "vamadeva",
  "Well done, prince. You brought rain only where it was needed.", "बहुत अच्छे, राजकुमार। तुमने वर्षा वहीं बरसाई, जहाँ उसकी आवश्यकता थी।",
  "One lesson remains. Rishi Jabali is waiting to teach you the arrow of the wind.", "एक पाठ शेष है। ऋषि जाबालि तुम्हें पवन का बाण सिखाने के लिए प्रतीक्षा कर रहे हैं।"),
 "ch9_m08": _praise("Jabali", "jabali",
  "Rama, you have mastered fire, rain and wind, and yet you remain humble.", "राम, तुमने अग्नि, वर्षा और पवन को साध लिया, फिर भी तुम विनम्र हो।",
  "Use these gifts only to protect others. Now go, the city needs your service.", "इन वरदानों का प्रयोग केवल दूसरों की रक्षा के लिए करना। अब जाओ, नगर को तुम्हारी सेवा चाहिए।"),
}

CH9 = [
 M("ch9_m01", "The sacred yagna", "पवित्र यज्ञ", "Story scene.", [G("WATCH", "The birth of Rama", "राम जन्म")], outfit="royal", film=FILM9 + BIRTH, quiet=True),
 M("ch9_m02", "Four brothers", "चार भाई", "Years have passed. Meet your brothers.", [
    G("TALK", "Speak with Lakshmana", "लक्ष्मण से बात करो", "lakshmana_young"),
    G("TALK", "Speak with Bharata", "भरत से बात करो", "bharata_young"),
    G("TALK", "Speak with Shatrughna", "शत्रुघ्न से बात करो", "shatrughna_young")], outfit="royal",
   intro=[(N, "The four princes grew up together. They learned the Vedas and the bow, and loved one another dearly.",
           "चारों राजकुमार साथ-साथ बड़े हुए। उन्होंने वेद और धनुर्विद्या सीखी, और एक-दूसरे से बहुत प्रेम करते थे।")]),
 M("ch9_m03", "Lessons of the guru", "गुरु की शिक्षा", "Train with Guru Vasishtha.", [
    G("REACH", "Go to the training ground in the east", "पूर्व में अभ्यास भूमि पर जाओ", "training_ground"),
    G("TALK", "Speak with Guru Vasishtha", "गुरु वसिष्ठ से बात करो", "vasishtha_guru"),
    G("HIT", "Hit the targets", "निशानों पर बाण चलाओ", "practice_target", 8, after=[
      ("Vasishtha", "Well done, Rama. A bow is strong, but the mind that holds it must be calm.", "बहुत अच्छे, राम। धनुष में बल होता है, पर उसे थामने वाला मन शांत होना चाहिए।")])], outfit="royal"),
 M("ch9_m06", "The fire arrow", "अग्नि अस्त्र", "Learn the Agni arrow from Vasishtha.", [
    G("HIT", "Light the fire altars with the Agni arrow", "आग्नेय बाण से यज्ञ-अग्नि जलाओ", "astra_agni", 3),
    G("WATCH", "Vasishtha speaks", "वसिष्ठ की बात सुनो")], outfit="royal", film=LESSON_AGNI),
 M("ch9_m07", "The rain arrow", "वरुण अस्त्र", "Learn the Varuna arrow from Vamadeva.", [
    G("HIT", "Put out the fires with the Varuna arrow", "वारुण बाण से अग्नि बुझाओ", "astra_varuna", 3),
    G("WATCH", "Vamadeva speaks", "वामदेव की बात सुनो")], outfit="royal", film=LESSON_VARUNA),
 M("ch9_m08", "The wind arrow", "वायु अस्त्र", "Learn the Vayu arrow from Jabali.", [
    G("HIT", "Turn the wind wheels with the Vayu arrow", "वायव्य बाण से पवन-चक्र घुमाओ", "astra_vayu", 3),
    G("WATCH", "Jabali speaks", "जाबालि की बात सुनो")], outfit="royal", film=LESSON_VAYU),
 M("ch9_m04", "Service to the people", "प्रजा की सेवा", "Bring what the evening worship needs.", [
    G("COLLECT", "Collect the flower baskets", "फूलों की टोकरियाँ इकट्ठी करो", "flowers", 3),
    G("COLLECT", "Collect the pots of Sarayu water", "सरयू के जल के कलश इकट्ठे करो", "sarayu_water", 2),
    G("REACH", "Return to the palace", "महल लौटो", "palace_court", after=[
      ("Sumantra", "Prince, a great sage waits in the court. The king asks for you.", "राजकुमार, सभा में एक महान ऋषि पधारे हैं। महाराज ने आपको बुलाया है।")])], outfit="royal",
   intro=[("Sumantra", "The evening worship is near, prince. The temple needs flowers and water from the Sarayu.", "संध्या पूजन का समय हो रहा है, राजकुमार। मंदिर के लिए फूल और सरयू का जल चाहिए।")]),
 M("ch9_m05", "Sage Vishwamitra arrives", "ऋषि विश्वामित्र का आगमन", "Story scene.", [G("WATCH", "", "")], outfit="royal", film=ARRIVAL, quiet=True),
]
TALK9 = {
 "lakshmana_young": [("Lakshmana", "Brother, wherever you go, I go. Even my shadow cannot come closer than I do.", "भैया, आप जहाँ जाएँगे, मैं वहीं जाऊँगा। मेरी परछाईं भी आपके उतने पास नहीं रहती।")],
 "bharata_young": [("Bharata", "Rama, when you speak, the people listen. Teach me to speak so gently.", "भैया, आप बोलते हैं तो सब सुनते हैं। मुझे भी ऐसी मधुर वाणी सिखाइए।")],
 "shatrughna_young": [("Shatrughna", "I have kept your arrows ready, brother. Guru Vasishtha is waiting in the east.", "भैया, मैंने आपके बाण तैयार रखे हैं। गुरु वसिष्ठ पूर्व में प्रतीक्षा कर रहे हैं।")],
 "vasishtha_guru": [("Vasishtha", "Before you lift the bow, remember why. It is for those who cannot protect themselves.", "धनुष उठाने से पहले याद रखो कि क्यों उठा रहे हो। यह उनके लिए है, जो अपनी रक्षा स्वयं नहीं कर सकते।"),
                    ("Rama", "I will remember, Gurudev.", "मैं याद रखूँगा, गुरुदेव।")],
}

MANTRAS = [
 S((3,2.6,103),(2,2.5,101),(0,2.0,96),(0,2.0,96), "Vishwamitra", "Sip the water of the Sarayu, Rama. Receive Bala and Atibala, and hunger and tiredness will not touch you.",
   "राम, सरयू का जल लेकर आचमन करो। बला और अतिबला विद्या ग्रहण करो। फिर भूख और थकान तुम्हें नहीं सताएँगी।", fov=42, cues=["burst 0,2,96"], sound="bell"),
]
ATTACK = [
 S((16,8,-36),(12,7,-44),(0,6,-66),(0,8,-70), N, "On the last night, the sky grew dark. Maricha and Subahu came to pour filth on the holy fire.",
   "अंतिम रात आकाश काला पड़ गया। मारीच और सुबाहु पवित्र अग्नि को अपवित्र करने आ पहुँचे।", sound="thunder", shade=NIGHT, cues=["move maricha_film 0,9,-90 0,7,-74"]),
 S((3,2.6,-52),(2,2.5,-54),(0,2.2,-58),(0,3,-66), "Rama", "See, Lakshmana. This arrow will not kill Maricha. It will carry him far beyond the sea.",
   "देखो लक्ष्मण, यह बाण मारीच का वध नहीं करेगा। उसे समुद्र के पार फेंक देगा।", fov=42, shade=NIGHT),
 S((10,6,-48),(8,7,-52),(0,7,-74),(0,20,-130), N, "The wind weapon struck Maricha and flung him a hundred yojanas away, into the ocean.",
   "मानवास्त्र मारीच को लगा और उसे सौ योजन दूर समुद्र में जा गिराया।", sound="boom", shade=NIGHT, cues=["burst 0,7,-74", "move maricha_film 0,7,-74 6,45,-150"]),
]
CH10 = [
 M("ch10_m01", "The road to the forest", "वन की ओर", "Walk with Sage Vishwamitra.", [
    G("TALK", "Speak with Sage Vishwamitra", "ऋषि विश्वामित्र से बात करो", "vishwamitra_start"),
    G("WATCH", "Receive the sacred knowledge", "पवित्र विद्या ग्रहण करो"),
    G("REACH", "Cross the river", "नदी पार करो", "river_far", after=[
      ("Lakshmana", "Listen, brother. The birds have stopped singing on this side.", "सुनिए भैया, इस ओर पक्षियों ने चहकना बंद कर दिया है।")])],
   outfit="royal", film=MANTRAS,
   intro=[("Lakshmana", "The city is far behind us now, brother. I have never seen such a great forest.", "अयोध्या बहुत पीछे छूट गई, भैया। ऐसा घना वन मैंने कभी नहीं देखा।")]),
 M("ch10_m02", "Tataka's forest", "ताटका वन", "Free the forest from Tataka.", [
    G("REACH", "Go deeper into the dark forest", "घने वन के भीतर जाओ", "tataka_woods", after=[
      ("Vishwamitra", "This was once a happy land, until Tataka laid it waste. Do not hesitate, Rama. A prince must protect his people.",
       "कभी यह भूमि हरी-भरी थी, जब तक ताटका ने इसे उजाड़ न दिया। संकोच मत करो, राम। प्रजा की रक्षा राजकुमार का धर्म है।"),
      ("Rama", "My father told me to obey you, Gurudev. For the good of all, I will do it.", "पिताजी ने आपकी आज्ञा मानने को कहा है, गुरुदेव। सबके कल्याण के लिए मैं यह करूँगा।")]),
    G("DEFEAT", "Defeat Tataka", "ताटका का वध करो", "tataka", after=[
      ("Vishwamitra", "The forest breathes again. You have done well, Rama.", "वन फिर से साँस ले रहा है। तुमने बहुत अच्छा किया, राम।")])],
   outfit="royal",
   intro=[("Vishwamitra", "Twang your bowstring, Rama. Let her know that someone has come who is not afraid.", "धनुष की टंकार करो, राम। उसे पता चले कि कोई निर्भय आया है।")]),
 M("ch10_m03", "The divine weapons", "दिव्य अस्त्र", "The sage teaches Rama the weapons of the gods.", [
    G("TALK", "Speak with Sage Vishwamitra", "ऋषि विश्वामित्र से बात करो", "vishwamitra_weapons"),
    G("REACH", "Walk to Siddhashrama", "सिद्धाश्रम तक चलो", "siddhashrama", after=[
      ("Vishwamitra", "This is Siddhashrama. For six days and nights I will sit in silence. The fire is in your care.", "यह सिद्धाश्रम है। मैं छह दिन और छह रात मौन रहूँगा। यज्ञ की रक्षा अब तुम्हारे हाथ है।")])], outfit="royal"),
 M("ch10_m04", "Guarding the yagna", "यज्ञ की रक्षा", "Keep the ashram safe.", [
    G("LIGHT", "Light the lamps around the sacred fire", "यज्ञ वेदी के चारों ओर दीप जलाओ", "diya", 6),
    G("DEFEAT", "Drive away the demons", "राक्षसों को भगाओ", "", 8, after=[
      ("Lakshmana", "They ran like leaves before the wind. But their leaders are still to come.", "वे आँधी में पत्तों की तरह भाग गए। पर उनके सरदार अभी बाकी हैं।")])], outfit="royal",
   intro=[("Lakshmana", "Night is falling. Let us light the lamps, so that no shadow can creep close.", "रात हो रही है। दीप जला दें, ताकि कोई छाया पास न आ सके।")]),
 M("ch10_m05", "Maricha and Subahu", "मारीच और सुबाहु", "The last night of the yagna.", [
    G("WATCH", "The sky grows dark", "आकाश में अँधेरा छा रहा है"),
    G("DEFEAT", "Defeat Subahu", "सुबाहु का वध करो", "subahu", after=[
      ("Vishwamitra", "The yagna is complete. King Janaka of Mithila holds a great sacrifice. Come, there is a bow you should see.",
       "यज्ञ पूर्ण हुआ। मिथिला के राजा जनक एक महायज्ञ कर रहे हैं। चलो, वहाँ एक धनुष है जो तुम्हें देखना चाहिए।")])], outfit="royal", film=ATTACK),
]
TALK10 = {
 "vishwamitra_start": [("Vishwamitra", "Wake, Rama. The morning worship is waiting, and the road is long.", "उठो राम। संध्या-वंदन का समय है, और मार्ग लंबा है।"),
                       ("Rama", "I am ready, Gurudev.", "मैं तैयार हूँ, गुरुदेव।")],
 "vishwamitra_weapons": [("Vishwamitra", "I am pleased with you. Take these weapons of the gods. They will come when you think of them.", "मैं तुमसे प्रसन्न हूँ। ये दिव्य अस्त्र ग्रहण करो। स्मरण करते ही ये तुम्हारे पास आ जाएँगे।"),
                         ("Rama", "Teach me also how to call them back, so that they harm no one without cause.", "इन्हें लौटाने की विधि भी सिखाइए, ताकि ये अकारण किसी को हानि न पहुँचाएँ।")],
}
CHAPTERS = {
 9: dict(title="Birth of Rama", place="Ayodhya", summary="Four princes are born and grow up in Ayodhya.", color="e0a526",
         level="res://scenes/levels/chapter_9_ayodhya.tscn", missions=CH9, film=[], talk=TALK9),
 10: dict(title="With Sage Vishwamitra", place="The forest", summary="Guard the sacred fire and face Tataka.", color="4f7a3c",
         level="res://scenes/levels/chapter_10_forest.tscn", missions=CH10, film=[
   S((20,18,128),(10,12,112),(0,2,70),(0,2,30), N, "Rama and Lakshmana walked behind Sage Vishwamitra, along the Sarayu, into lands they had never seen.",
     "राम और लक्ष्मण ऋषि विश्वामित्र के पीछे-पीछे सरयू के किनारे चलते हुए अनजान प्रदेशों में पहुँचे।", sound="conch")], talk=TALK10),
}
_built = build(CHAPTERS)
# The rishi's praise is the mission's second film.
from story_5_6 import add
for _m in _built[9]["missions"]:
    if _m["id"] in PRAISE:
        _m["finale"] = []
        for _i, _s in enumerate(PRAISE[_m["id"]]):
            add(f'{_m["id"]}_finale_{_i+1}', _s["line"]); _m["finale"].append(dict(_s, voice=f'{_m["id"]}_finale_{_i+1}'))
DATA.update(_built)


# A foe that only one astra can end: someone calls for it.
from story_5_6 import add
add('finish_khara', ('Lakshmana', "His armour turns common arrows, brother! Use Indra's arrow, the gift of sage Agastya.", 'भैया, साधारण बाण इसका कवच नहीं भेद सकते! महर्षि अगस्त्य का दिया इन्द्र का बाण चलाइए।'))
add('finish_subahu', ('Vishwamitra', 'Rama, only fire will end Subahu. Call the Agni arrow!', 'राम, सुबाहु का अंत अग्नि से ही होगा। आग्नेय अस्त्र चलाओ!'))
add('finish_kumbhakarna', ('Vibhishana', 'Lord, common arrows cannot fell him. Use the arrow of Indra!', 'प्रभु, साधारण बाण इसे नहीं गिरा सकते। इन्द्र का अस्त्र चलाइए!'))
add('finish_ravana', ('Matali', 'Lord, his hour has come. Loose the weapon of Brahma!', 'प्रभु, इसकी घड़ी आ गई है। अब ब्रह्मास्त्र चलाइए!'))
