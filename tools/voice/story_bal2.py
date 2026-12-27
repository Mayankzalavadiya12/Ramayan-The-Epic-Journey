"""Bal Kand, after Valmiki: the third and fourth chapters of the story. Inside
the game they are numbers 11 and 12."""
from story_5_6 import G, S, M, N, DATA, build

# Close pictures of the people on the royal pavilion.
def right(en_who, en, hi, **kw):   # the person standing at x = 1.4
    return S((0.5,3.1,-36.0),(0.7,3.05,-36.6),(1.4,2.75,-40),(1.4,2.75,-40), en_who, en, hi, fov=36, **kw)
def left(en_who, en, hi, **kw):    # the person standing at x = -1.4
    return S((-0.5,3.1,-36.0),(-0.7,3.05,-36.6),(-1.4,2.75,-40),(-1.4,2.75,-40), en_who, en, hi, fov=36, **kw)

# ------------------------------------------------------------ Journey to Mithila
FILM11 = [
 S((22,18,126),(12,11,110),(0,2,70),(0,3,20), N, "The yagna was complete. With the sage and the hermits, Rama and Lakshmana set out for Mithila, where King Janaka held a great sacrifice.",
   "यज्ञ पूर्ण हुआ। ऋषि विश्वामित्र और मुनियों के साथ राम और लक्ष्मण मिथिला की ओर चले, जहाँ राजा जनक महायज्ञ कर रहे थे।", sound="conch"),
]
GANGA = [
 S((14,6,86),(8,4,80),(0,0,62),(0,1,58), "Vishwamitra", "Long ago, sixty thousand sons of King Sagara were burnt to ashes. Only the water of heaven could set them free.",
   "बहुत पहले राजा सगर के साठ हज़ार पुत्र भस्म हो गए थे। केवल स्वर्ग का जल ही उन्हें मुक्ति दे सकता था।"),
 S((-10,3,82),(-6,3,76),(0,4,62),(0,12,56), "Vishwamitra", "Bhagiratha stood in penance for long years, until Ganga agreed to come down to the earth.",
   "भगीरथ ने वर्षों तक तपस्या की, तब गंगा धरती पर उतरने को तैयार हुईं।", sound="bell", cues=["burst 0,6,62"]),
 S((0,9,92),(0,6,84),(0,14,56),(0,1,62), "Vishwamitra", "Lord Shiva caught her in his matted hair, and from there she followed Bhagiratha, all the way to the sea.",
   "भगवान शिव ने उन्हें अपनी जटाओं में धारण किया, और वहाँ से वे भगीरथ के पीछे-पीछे सागर तक बहती चली गईं।", sound="thunder", cues=["burst 0,12,62","burst 0,2,62"]),
]
AHALYA = [
 S((7,3.5,14),(4,2.8,9),(0,1.4,0),(0,1.5,0), N, "As Rama stepped into the ashram, the curse came to its end. Ahalya, unseen for long ages, shone before them like a flame freed from smoke.",
   "राम के आश्रम में पैर रखते ही शाप का अंत हुआ। युगों से अदृश्य अहल्या धुएँ से मुक्त अग्निशिखा की तरह प्रकट हुईं।", sound="bell", cues=["burst 0,1.5,0","show ahalya_film"]),
 S((-3,2.0,5.5),(-2.4,1.9,4.8),(0,1.3,0),(0,1.3,0), N, "Rama and Lakshmana bowed and touched her feet, and she welcomed them as honoured guests.",
   "राम और लक्ष्मण ने झुककर उनके चरण छुए, और अहल्या ने अतिथि के रूप में उनका सत्कार किया।", fov=40, cues=["burst 0,3,0"]),
]
CH11 = [
 M("ch11_m01", "The road to Mithila", "मिथिला का मार्ग", "Walk with Sage Vishwamitra to the Ganga.", [
    G("TALK", "Speak with Sage Vishwamitra", "ऋषि विश्वामित्र से बात करो", "vishwamitra_road"),
    G("REACH", "Walk to the bank of the Ganga", "गंगा के तट तक चलो", "ganga_bank", after=[
      ("Lakshmana", "Look, brother, how wide this river is. Gurudev, where does it come from?", "देखिए भैया, कितनी विशाल नदी है। गुरुदेव, यह कहाँ से आई है?")])], outfit="royal"),
 M("ch11_m02", "The coming of the Ganga", "गंगा अवतरण", "Hear how the Ganga came to the earth.", [
    G("TALK", "Ask Sage Vishwamitra about the Ganga", "ऋषि विश्वामित्र से गंगा की कथा पूछो", "vishwamitra_ganga"),
    G("WATCH", "Hear the story", "कथा सुनो"),
    G("COLLECT", "Gather flowers to worship the Ganga", "गंगा पूजन के लिए फूल इकट्ठे करो", "flowers", 4, after=[
      ("Vishwamitra", "You listen well, Rama. Now cross the river. Mithila lies beyond.", "तुम ध्यान से सुनते हो, राम। अब नदी पार करो। उस पार मिथिला है।")])], outfit="royal", film=GANGA),
 M("ch11_m03", "The silent ashram", "सूना आश्रम", "An old hermitage stands empty.", [
    G("REACH", "Go to the empty ashram", "सूने आश्रम में जाओ", "gautama_ashram", after=[
      ("Rama", "Gurudev, this ashram is beautiful. Why does no one live here?", "गुरुदेव, यह आश्रम कितना सुंदर है। यहाँ कोई रहता क्यों नहीं?"),
      ("Vishwamitra", "It was the home of the sage Gautama. A wrong was done here by deceit, and in anger he cursed his wife Ahalya to live unseen, until you came.",
       "यह ऋषि गौतम का आश्रम था। यहाँ छल से एक अनर्थ हुआ, और क्रोध में उन्होंने पत्नी अहल्या को शाप दिया कि तुम्हारे आने तक वे अदृश्य रहें।")]),
    G("LIGHT", "Light the lamps of the ashram", "आश्रम के दीप जलाओ", "diya", 5)], outfit="royal"),
 M("ch11_m04", "Ahalya is freed", "अहल्या उद्धार", "The long curse ends.", [
    G("WATCH", "Enter the hermitage", "कुटिया में प्रवेश करो"),
    G("TALK", "Speak with Ahalya", "माता अहल्या से बात करो", "ahalya"),
    G("TALK", "Speak with Sage Gautama", "ऋषि गौतम से बात करो", "gautama")], outfit="royal", film=AHALYA),
 M("ch11_m05", "The gates of Mithila", "मिथिला का द्वार", "King Janaka comes to welcome the sage.", [
    G("REACH", "Walk to the gates of Mithila", "मिथिला के द्वार तक चलो", "mithila_gate"),
    G("TALK", "Speak with King Janaka", "राजा जनक से बात करो", "janaka_gate")], outfit="royal",
   intro=[("Lakshmana", "I can see banners, brother. That must be Mithila.", "भैया, ध्वजाएँ दिख रही हैं। वही मिथिला होगी।")]),
]
TALK11 = {
 "vishwamitra_road": [("Vishwamitra", "Janaka of Mithila keeps a wonderful bow that no one has been able to string. Come and see it.", "मिथिला के राजा जनक के पास एक अद्भुत धनुष है, जिस पर कोई प्रत्यंचा नहीं चढ़ा सका। चलो, उसे देखो।"),
                      ("Rama", "As you wish, Gurudev.", "जैसी आपकी आज्ञा, गुरुदेव।")],
 "vishwamitra_ganga": [("Vishwamitra", "This is the Ganga, Rama, who washes away sorrow. Sit, and I will tell you how she came to us.", "यह पतित पावनी गंगा हैं, राम। बैठो, मैं बताता हूँ कि ये धरती पर कैसे आईं।")],
 "ahalya": [("Ahalya", "Rama, I have waited through many long years. Your coming has given me back my life.", "राम, मैंने बहुत लंबे समय तक प्रतीक्षा की है। तुम्हारे आने से मुझे नया जीवन मिला है।"),
            ("Rama", "Mother, we are blessed to see you. Please give us your blessing.", "माता, आपके दर्शन से हम धन्य हुए। हमें आशीर्वाद दीजिए।")],
 "gautama": [("Gautama", "The curse is over, and my heart is at peace. May your path always be bright, Rama.", "शाप समाप्त हुआ, और मेरा मन शांत है। तुम्हारा मार्ग सदा उज्ज्वल रहे, राम।")],
 "janaka_gate": [("King Janaka", "Mithila is blessed by your coming, great sage. Who are these two young men, bright as the gods?", "महर्षि, आपके आगमन से मिथिला धन्य हुई। देवताओं के समान तेजस्वी ये दोनों कुमार कौन हैं?"),
                 ("Vishwamitra", "They are the sons of King Dasharatha. They have come to see your bow.", "ये राजा दशरथ के पुत्र हैं। आपका धनुष देखने आए हैं।")],
}

# ------------------------------------------------------------ Sita's Swayamvar
VOW = [
 right("King Janaka", "While I was ploughing the sacred ground, a baby girl rose from the furrow. I named her Sita, and raised her as my daughter.",
   "यज्ञ भूमि जोतते समय हल की रेखा से एक कन्या प्रकट हुई। मैंने उसका नाम सीता रखा, और उसे अपनी पुत्री बनाकर पाला।"),
 right("King Janaka", "The bow of Lord Shiva has been kept in my family. I vowed that only the one who can string it shall marry her.",
   "भगवान शिव का धनुष हमारे कुल में रखा है। मैंने प्रण किया है कि जो इस पर प्रत्यंचा चढ़ाएगा, वही सीता का वरण करेगा।"),
 left("Vishwamitra", "Many kings have tried, and could not even lift it. Let Rama see the bow, O king.",
   "बहुत से राजा आए, पर इसे उठा भी न सके। राजन, राम को वह धनुष दिखाइए।"),
]
BOW = [
 S((8,4.5,-17),(5.5,3.2,-20),(0,1.4,-26),(0,1.4,-26), N, "The great bow lay in an iron chest that hundreds of strong men had dragged forward. Kings had tried to lift it, and gone home in shame.",
   "विशाल धनुष लोहे की पेटी में था, जिसे सैकड़ों बलवान खींचकर लाए थे। अनेक राजा उसे उठाने आए, और लज्जित होकर लौट गए।", sound="bell"),
 S((3.2,2.4,-21),(2.6,2.4,-21.6),(0,2.0,-25),(0,3.0,-26), N, "With the sage's blessing, Rama lifted the bow like a garland, and strung it.",
   "गुरु का आशीर्वाद पाकर राम ने धनुष को फूलों की माला की तरह सहज उठा लिया, और प्रत्यंचा खींची।", fov=46,
   cues=["move BowWhole 0,1.55,-26 0,2.9,-25.4", "burst 0,3,-25.4"]),
 S((0,4,-14),(0,3,-18),(0,2.6,-26),(0,2.0,-26), N, "The bow broke in the middle, with a sound like thunder, and the earth shook.",
   "धनुष बीच से टूट गया। बिजली के कड़कने जैसा घोर शब्द हुआ, और धरती काँप उठी।", sound="boom",
   cues=["hide BowWhole", "show BowBroken", "burst 0,2.8,-25.6", "burst -2,2,-26", "burst 2,2,-26"]),
 S((4.2,3.2,-20),(3.6,3.1,-20.6),(3.0,1.7,-25),(3.0,1.7,-25), "King Janaka", "I have seen the strength of Rama. My daughter Sita, dearer to me than life, shall be his bride.",
   "मैंने राम का पराक्रम देख लिया। प्राणों से प्यारी मेरी पुत्री सीता अब उन्हीं की होगी।", fov=40),
]
WEDDING = [
 S((5.5,4.8,-25),(3.5,4.0,-29),(0,2.4,-39),(0,2.4,-39), N, "King Dasharatha came from Ayodhya with his sons and his people. In one holy hour, four weddings were made.",
   "राजा दशरथ अपने पुत्रों और प्रजा के साथ अयोध्या से आए। एक ही शुभ मुहूर्त में चार विवाह संपन्न हुए।", sound="conch", cues=["burst 0,6,-39"]),
 S((0,4.0,-34.2),(0.3,3.7,-34.8),(0.6,2.4,-39),(0.8,2.5,-39), "King Janaka", "Rama, this is my daughter Sita. She will walk beside you in every duty. Take her hand.",
   "राम, यह मेरी पुत्री सीता है। यह हर धर्म में तुम्हारे साथ चलेगी। इसका हाथ थामो।", fov=42, cues=["burst 0,5,-37"]),
 S((0,3.4,-31),(0,3.0,-32.5),(0,2.6,-37.6),(0,2.6,-37.6), N, "Rama married Sita, Lakshmana married Urmila, Bharata married Mandavi, and Shatrughna married Shrutakirti. Flowers fell from the sky.",
   "राम का सीता से, लक्ष्मण का उर्मिला से, भरत का माण्डवी से, और शत्रुघ्न का श्रुतकीर्ति से विवाह हुआ। आकाश से फूल बरसे।", sound="bell", fov=44, cues=["burst -3,5,-37", "burst 3,5,-37", "burst 0,6,-37"]),
 S((14,12,4),(8,9,-6),(0,3,-38),(0,4,-50), N, "On the way home, the warrior sage Parashurama stopped them. When Rama strung the bow of Vishnu too, he bowed and went away. And Ayodhya welcomed its princes home.",
   "लौटते समय परशुराम ने उनका मार्ग रोका। राम ने विष्णु का धनुष भी चढ़ा दिया, तो वे प्रणाम करके चले गए। और अयोध्या ने अपने राजकुमारों का स्वागत किया।", sound="conch"),
]
CH12 = [
 M("ch12_m01", "The city of Mithila", "मिथिला नगरी", "Meet the people of Mithila.", [
    G("TALK", "Speak with the flower seller", "फूल बेचने वाली से बात करो", "mithila_flowers"),
    G("TALK", "Speak with the old man", "वृद्ध से बात करो", "mithila_elder"),
    G("REACH", "Go to the royal court", "राजसभा में जाओ", "janaka_court")], outfit="royal"),
 M("ch12_m02", "Janaka's vow", "जनक का प्रण", "Hear about Sita and the bow of Shiva.", [
    G("TALK", "Speak with King Janaka", "राजा जनक से बात करो", "janaka_court_talk"),
    G("WATCH", "Hear the king's vow", "राजा का प्रण सुनो")], outfit="royal", film=VOW),
 M("ch12_m03", "The sacrifice ground", "यज्ञ भूमि", "Make the ground ready for the bow.", [
    G("COLLECT", "Gather flowers for the bow", "धनुष पूजन के लिए फूल इकट्ठे करो", "flowers", 3),
    G("LIGHT", "Light the lamps around the bow", "धनुष के चारों ओर दीप जलाओ", "diya", 6, after=[
      ("King Janaka", "All is ready. Bring forward the bow of Shiva!", "सब तैयार है। शिव धनुष को आगे लाया जाए!")])], outfit="royal"),
 M("ch12_m04", "The bow of Shiva", "शिव धनुष", "Lift the bow that no king could move.", [
    G("REACH", "Step up to the bow", "धनुष के पास जाओ", "bow_place"),
    G("WATCH", "Lift the bow", "धनुष उठाओ")], outfit="royal", film=BOW,
   intro=[("Vishwamitra", "Rama, my child, look upon the bow.", "वत्स राम, इस धनुष को देखो।"),
          ("Rama", "With your leave, Gurudev, I will try to lift it.", "आपकी आज्ञा हो गुरुदेव, तो मैं इसे उठाने का प्रयत्न करूँ।")]),
 M("ch12_m05", "The four weddings", "चार विवाह", "Ayodhya comes to Mithila.", [
    G("TALK", "Speak with King Dasharatha", "राजा दशरथ से बात करो", "dasharatha_mithila"),
    G("COLLECT", "Gather flowers for the garlands", "वरमाला के लिए फूल इकट्ठे करो", "flowers", 4),
    G("TALK", "Speak with Sita", "सीता से बात करो", "sita_mithila"),
    G("WATCH", "The wedding", "विवाह")], outfit="royal", film=WEDDING,
   intro=[("King Janaka", "Messengers have flown to Ayodhya. King Dasharatha has arrived!", "दूत अयोध्या गए थे। महाराज दशरथ पधार चुके हैं!")]),
]
TALK12 = {
 "mithila_flowers": [("Flower seller", "Have you come for the bow, prince? So many kings came, so proud, and not one could move it.", "राजकुमार, आप भी धनुष के लिए आए हैं? कितने ही अभिमानी राजा आए, पर कोई उसे हिला न सका।")],
 "mithila_elder": [("Old man", "Our Princess Sita is as gentle as she is wise. We pray she finds a worthy husband.", "हमारी राजकुमारी सीता जितनी बुद्धिमान हैं, उतनी ही कोमल। हम प्रार्थना करते हैं कि उन्हें योग्य वर मिले।")],
 "janaka_court_talk": [("King Janaka", "Welcome, princes. You ask about the bow. Then first hear about my daughter.", "स्वागत है, राजकुमारो। आप धनुष के बारे में पूछते हैं, तो पहले मेरी पुत्री के बारे में सुनिए।")],
 "dasharatha_mithila": [("King Dasharatha", "My son, the whole road from Ayodhya, I thought only of you. You have made our family proud.", "पुत्र, अयोध्या से पूरे मार्ग में बस तुम्हारा ही ध्यान था। तुमने कुल का मान बढ़ाया है।"),
                       ("Rama", "It is your blessing, father, and the grace of my teacher.", "यह आपका आशीर्वाद और गुरुदेव की कृपा है, पिताश्री।")],
 "sita_mithila": [("Sita", "My father's vow is fulfilled. Wherever your duty leads, my lord, I will walk with you.", "पिताजी का प्रण पूरा हुआ। आपका धर्म आपको जहाँ ले जाए, मैं आपके साथ चलूँगी।"),
                  ("Rama", "And I will keep you in my heart, always.", "और आप सदा मेरे हृदय में रहेंगी।")],
}
CHAPTERS = {
 11: dict(title="Journey to Mithila", place="The road to Mithila", summary="Hear of the Ganga and free Ahalya.", color="3f7f8a",
          level="res://scenes/levels/chapter_11_road.tscn", missions=CH11, film=FILM11, talk=TALK11),
 12: dict(title="Sita's Swayamvar", place="Mithila", summary="Lift the bow of Shiva and win Sita's hand.", color="b0533f",
          level="res://scenes/levels/chapter_12_mithila.tscn", missions=CH12, film=[
   S((34,24,110),(12,13,84),(0,6,-20),(0,7,-50), N, "Mithila, the city of King Janaka, was dressed for a great sacrifice. Kings and sages had come from every land.",
     "राजा जनक की नगरी मिथिला महायज्ञ के लिए सजी थी। देश-देश से राजा और ऋषि आए थे।", sound="conch")], talk=TALK12),
}
DATA.update(build(CHAPTERS))
