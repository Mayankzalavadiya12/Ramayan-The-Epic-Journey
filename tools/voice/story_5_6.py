"""Chapters 5 and 6, after the Sundara Kanda and the Yuddha Kanda of Valmiki.
Lines are (speaker, English, Hindi). Run make_text.py after a change.
build_chapters_5_6.gd reads the JSON that this file writes."""
import json, os

def G(kind, text, hi, target="", count=1, after=()):
    return dict(kind=kind, text=text, hi=hi, target=target, count=count, after=list(after))

def S(f, t, lf, lt, speaker, en, hi, fov=50, cues=(), sound="", shade=None):
    return dict(f=f, t=t, lf=lf, lt=lt, line=(speaker, en, hi), fov=fov, cues=list(cues), sound=sound, shade=shade)

def M(id, title, hi, summary, goals, outfit="hanuman", intro=(), film=None, quiet=False, level=""):
    return dict(id=id, title=title, hi=hi, summary=summary, goals=goals, outfit=outfit, intro=list(intro), film=film, quiet=quiet, level=level)

N = "Narrator"
NIGHT = [0.02, 0.04, 0.14, 0.45]

# ------------------------------------------------------------ Chapter 5
FILM5 = [
 S((60,26,150),(30,20,140),(0,4,100),(0,4,40), N, "The vanaras searched the south for Sita until their time was over. At the edge of the ocean, they could go no further.",
   "वानर सीता को खोजते हुए दक्षिण तक आ पहुँचे। अवधि बीत चुकी थी, और सामने था अथाह समुद्र।", sound="conch"),
 S((10,3,126),(7,2.8,124),(0,2.4,116),(0,2.4,116), N, "There the old eagle Sampati told them: Sita is in Lanka, a hundred yojanas across the sea.",
   "वहाँ बूढ़े गिद्धराज सम्पाती ने बताया, सीता लंका में हैं, इस समुद्र के सौ योजन पार।", fov=44),
 S((-6,2.6,124),(-4,2.5,123),(0,2.2,116),(0,2.2,116), "Angada", "Who among us can leap a hundred yojanas, and come back again? Speak, heroes.",
   "हममें कौन है जो सौ योजन लाँघकर जाए, और लौट भी आए? बोलो, वीरो।", fov=40),
]
CH5 = [
 M("ch5_m01", "Remember your strength", "अपना बल याद करो", "Jambavan reminds Hanuman who he is.", [
    G("TALK", "Speak with Jambavan", "जाम्बवान से बात करो", "jambavan"),
    G("WATCH", "Listen to Jambavan", "जाम्बवान की बात सुनो"),
    G("REACH", "Climb Mount Mahendra for the leap", "छलांग के लिए महेन्द्र पर्वत पर चढ़ो", "mahendra_peak", after=[
      ("Hanuman", "Like an arrow from the bow of Rama, I will fly to Lanka. If Sita is not there, I will search the heavens.",
       "श्रीराम के धनुष से छूटे बाण की तरह मैं लंका जाऊँगा। सीता वहाँ न मिलीं, तो स्वर्ग तक खोजूँगा।")])],
   intro=[("Hanuman", "They all speak of the sea, and I sit silent. What can one vanara do against it?",
           "सब समुद्र की बात कर रहे हैं, और मैं चुप बैठा हूँ। एक वानर इसके सामने क्या कर सकता है?")],
   film=[
    S((4,2.6,122),(3,2.5,121),(0,2.2,116),(0,2.2,116), "Jambavan", "Hero, why are you silent? You are the son of the wind. No one in the three worlds is your equal in strength.",
      "वीर, तुम चुप क्यों हो? तुम पवनपुत्र हो। बल में तीनों लोकों में तुम्हारे समान कोई नहीं।", fov=40),
    S((-3,2.4,122),(-2.4,2.3,121),(3,2.2,117),(3,2.2,117), "Jambavan", "As a child you leapt at the rising sun, taking it for a fruit. Arise, Hanuman! All of us look to you.",
      "बचपन में तुमने उगते सूरज को फल समझकर छलांग लगाई थी। उठो हनुमान! हम सब तुम्हारी ओर देख रहे हैं।", fov=40),
    S((14,4,132),(20,7,140),(3,3,117),(3,8,117), N, "Hearing his own story, Hanuman grew, and grew, like the sea at the full moon.",
      "अपनी ही गाथा सुनकर हनुमान बढ़ने लगे, जैसे पूर्णिमा को समुद्र उमड़ता है।", cues=["grow hanuman_film 4.5"], sound="roar")]),
 M("ch5_m02", "Across the ocean", "सागर पार", "Fly over the ocean to Lanka.", [
    G("REACH", "Leap south over the ocean", "समुद्र के ऊपर दक्षिण की ओर छलांग लगाओ", "mainaka", after=[
      ("Mainaka", "I am Mainaka, risen from the sea. Your father once saved me. Rest on my peak, son of the wind.",
       "मैं मैनाक हूँ, सागर से उठा पर्वत। तुम्हारे पिता ने कभी मेरी रक्षा की थी। पवनपुत्र, मेरे शिखर पर विश्राम कर लो।"),
      ("Hanuman", "Your love has refreshed me already. But I promised not to stop until my master's work is done.",
       "आपके स्नेह से ही मेरी थकान मिट गई। पर प्रभु का काम पूरा होने तक मैं नहीं रुकूँगा।")]),
    G("TALK", "Face Surasa, the mother of serpents", "नागमाता सुरसा का सामना करो", "surasa", after=[
      ("Surasa", "You entered my mouth, and came out again! The gods sent me to test you. Go, and bring Sita and Rama together.",
       "तुम मेरे मुख में गए, और लौट भी आए! देवताओं ने मुझे तुम्हारी परीक्षा के लिए भेजा था। जाओ, सीता को राम से मिलाओ।")]),
    G("REACH", "Something is dragging your shadow. Go down to the rock", "कोई तुम्हारी छाया खींच रहा है। चट्टान पर उतरो", "simhika_rock", after=[
      ("Simhika", "At last, a big meal! I catch the shadow, and the flier falls into my mouth.",
       "बहुत दिनों बाद बड़ा भोजन मिला! मैं छाया पकड़ती हूँ, और उड़ने वाला मेरे मुख में आ गिरता है।")]),
    G("DEFEAT", "Defeat Simhika, who catches shadows", "छाया पकड़ने वाली सिंहिका को हराओ", "simhika"),
    G("REACH", "Fly on to the shore of Lanka", "लंका के तट तक उड़ो", "lanka_shore")],
   intro=[("Hanuman", "Jai Shri Ram!", "जय श्री राम!")]),
 M("ch5_m03", "The gate of Lanka", "लंका का द्वार", "The guardian of the city stands in the way.", [
    G("REACH", "Go to the gate of Lanka", "लंका के द्वार तक जाओ", "lanka_gate", after=[
      ("Lankini", "Stop, monkey! I am Lanka herself. No one enters while I guard this gate.",
       "रुक जा, वानर! मैं स्वयं लंका हूँ। मेरे पहरे में इस द्वार से कोई भीतर नहीं जा सकता।")]),
    G("DEFEAT", "Defeat Lankini, the guardian", "नगर की रक्षिका लंकिनी को हराओ", "lankini", after=[
      ("Lankini", "Enough. Brahma told me: when a vanara overcomes you, the end of the demons is near. Enter.",
       "बस करो। ब्रह्माजी ने कहा था, जिस दिन कोई वानर तुझे हरा दे, समझना राक्षसों का अंत निकट है। भीतर जाओ।")]),
    G("REACH", "Enter the city", "नगर में प्रवेश करो", "inside_lanka")],
   intro=[("Narrator", "By evening Hanuman stood before Lanka, the city of gold on the peak of Trikuta.",
           "साँझ होते-होते हनुमान त्रिकूट पर बसी सोने की लंका के सामने खड़े थे।")]),
 M("ch5_m04", "City of gold", "सोने की लंका", "Search Lanka without being seen.", [
    G("REACH", "Search Ravana's palace. Do not let the guards see you", "रावण का महल खोजो। पहरेदार तुम्हें देख न पाएँ", "ravana_palace", after=[
      ("Hanuman", "Gold, jewels, sleeping queens. But Sita would neither sleep nor feast without Rama. She is not here.",
       "सोना, रत्न, सोई हुई रानियाँ। पर राम के बिना सीता न सो सकती हैं, न उत्सव मना सकती हैं। वे यहाँ नहीं हैं।")]),
    G("REACH", "One garden is left: the Ashoka grove", "एक उपवन बाकी है, अशोक वाटिका", "ashoka_grove", after=[
      ("Hanuman", "Under that tree, thin with sorrow, yet shining. It can only be Sita.",
       "उस वृक्ष के नीचे, शोक से दुर्बल, फिर भी तेजस्विनी। ये सीता ही हो सकती हैं।")])],
   outfit="hanuman_small",
   intro=[("Hanuman", "A great body will be seen. I will be small, and search every house while the city sleeps.",
           "बड़ा शरीर दिख जाएगा। मैं छोटा रूप धरकर, सोते हुए नगर का घर-घर खोजूँगा।")]),
 M("ch5_m05", "Rama's message", "राम का संदेश", "Give Sita the ring of Rama.", [
    G("WATCH", "Hide in the tree", "वृक्ष पर छिपे रहो"),
    G("TALK", "Come down and speak with Sita", "नीचे उतरकर सीता से बात करो", "sita"),
    G("WATCH_TALK", "Offer to carry her home", "उन्हें साथ ले चलने को कहो", "sita")],
   outfit="hanuman_small",
   film=[
    S((-30,4,-92),(-36,3.4,-98),(-48,2.6,-108),(-48,2.6,-108), N, "Before dawn Ravana came to the grove, with his queens and their lamps.",
      "भोर से पहले रावण दीप लिए रानियों के साथ वाटिका में आया।", cues=["move ravana_grove -44,1.5,-100 -46.5,1.5,-106"], sound="conch", shade=NIGHT),
    S((-43,3.2,-103),(-44,3.1,-104),(-46.5,3.2,-106),(-46.5,3.2,-106), "Ravana", "Sita, why do you weep for a man who wanders the forest? Be my queen. I give you two months to decide.",
      "सीता, वन में भटकते एक मनुष्य के लिए क्यों रोती हो? मेरी रानी बनो। तुम्हें दो महीने का समय देता हूँ।", fov=40, shade=NIGHT),
    S((-46,2.6,-105),(-46.6,2.5,-105.6),(-48,2.3,-108),(-48,2.3,-108), "Sita", "Turn your heart away from me. Return me to Rama, and save your city. A blade of grass is worth more to me than you.",
      "मुझसे अपना मन हटा लो। मुझे राम को लौटा दो, और अपनी नगरी बचा लो। तुम मेरे लिए तिनके के बराबर भी नहीं।", fov=36, shade=NIGHT),
    S((-40,3,-100),(-38,3.4,-97),(-48,2.4,-108),(-48,2.4,-108), "Trijata", "Sisters, do not trouble her. I dreamed that Rama came for her, and that Lanka burned.",
      "बहनो, इन्हें मत सताओ। मैंने स्वप्न देखा है, राम इन्हें लेने आए हैं, और लंका जल रही है।", cues=["hide ravana_grove", "show trijata_film"], shade=NIGHT),
    S((-45.5,2.8,-104),(-46,2.7,-104.6),(-48,2.8,-108),(-48,2.8,-108), "Hanuman", "If I appear at once, she may fear a trick of Ravana. I will first sing softly of Rama.",
      "मैं अचानक सामने गया, तो वे इसे रावण की माया समझेंगी। पहले धीरे से राम की कथा गाऊँगा।", fov=40, shade=NIGHT)]),
 M("ch5_m06", "Lanka on fire", "लंका दहन", "Let Ravana learn who has come.", [
    G("DEFEAT", "Break the grove and beat Ravana's soldiers", "वाटिका उजाड़ो और रावण के सैनिकों को हराओ", "", 8),
    G("DEFEAT", "Defeat prince Aksha", "राजकुमार अक्ष को हराओ", "aksha", after=[
      ("Narrator", "Then Indrajit came, and loosed the weapon of Brahma. Out of respect for Brahma, Hanuman let it bind him.",
       "तब इन्द्रजीत आया और उसने ब्रह्मास्त्र चलाया। ब्रह्मा का मान रखने के लिए हनुमान बँध गए।")]),
    G("WATCH", "Stand before Ravana", "रावण के सामने खड़े हो"),
    G("LIGHT", "Set the towers of Lanka alight", "लंका के महलों में आग लगाओ", "roof", 6, after=[
      ("Hanuman", "What have I done? If the fire has reached Sita, all is lost. I must see her.",
       "यह मैंने क्या किया? यदि आग सीता तक पहुँची, तो सब व्यर्थ हो जाएगा। मुझे उन्हें देखना होगा।")]),
    G("REACH", "See that Sita is safe", "देखो कि सीता सुरक्षित हैं", "ashoka_return", after=[
      ("Sita", "You are safe! Go now, and tell my lord to come soon.", "तुम कुशल हो! अब जाओ, और प्रभु से कहना, शीघ्र आएँ।")]),
    G("TALK", "Leap home and bring Rama the news", "लौटकर श्रीराम को समाचार दो", "rama_waits")],
   film=[
    S((10,5,-104),(14,4.2,-107),(22,3,-116),(22,3,-116), "Ravana", "Who are you, monkey, and who sent you to break my garden?",
      "कौन है तू, वानर? और किसके भेजने पर तूने मेरा उपवन उजाड़ा?", sound="war_drums"),
    S((24,3,-108),(23,2.8,-109),(20,2.6,-113),(20,2.6,-113), "Hanuman", "I am the messenger of Rama. Return Sita with honour, or no one in the three worlds can save you.",
      "मैं श्रीराम का दूत हूँ। सीता को आदर सहित लौटा दो, नहीं तो तीनों लोकों में तुम्हें कोई नहीं बचा सकता।", fov=40),
    S((14,3,-108),(15,2.8,-109),(17,2.6,-115),(17,2.6,-115), "Vibhishana", "Brother, a messenger must not be killed. Punish him if you will, but spare his life.",
      "भैया, दूत का वध धर्म नहीं। दण्ड देना हो तो दें, पर उसके प्राण न लें।", fov=40),
    S((17,5,-106),(20,4,-107),(21,2.5,-115),(21,2.5,-115), "Ravana", "A monkey loves his tail. Wrap it in oiled cloth, set it on fire, and drive him through the streets!",
      "वानर को अपनी पूँछ प्यारी होती है। इसकी पूँछ में तेल के कपड़े लपेटकर आग लगाओ, और नगर भर में घुमाओ!", sound="roar"),
    S((27,4,-104),(30,7,-100),(20,2.6,-113),(20,4,-113), N, "Sita prayed to the god of fire, and the flames felt cool to Hanuman. He burst his ropes and sprang to the roofs.",
      "सीता ने अग्निदेव से प्रार्थना की, और आग हनुमान को शीतल लगने लगी। वे बंधन तोड़कर अटारियों पर जा चढ़े।", cues=["burst 20,3,-113", "move hanuman_court 20,2,-113 24,12,-108"], sound="explosion")]),
]
# Words said when someone is spoken to.
TALK5 = {
 "jambavan": [("Jambavan", "Come near, son of the wind. There is something you have forgotten.", "पास आओ, पवनपुत्र। तुम कुछ भूल बैठे हो।")],
 "surasa": [("Surasa", "The gods have given you to me as food. None passes unless he enters my mouth!", "देवताओं ने तुम्हें मेरा आहार बनाया है। मेरे मुख में आए बिना कोई आगे नहीं जा सकता!"),
            ("Hanuman", "Then open it wide, mother.", "तो अपना मुख बड़ा कीजिए, माता।")],
 "sita": [("Sita", "Who are you? Is this a dream, or another of Ravana's shapes?", "तुम कौन हो? यह स्वप्न है, या रावण का कोई और रूप?"),
          ("Hanuman", "Mother, I am Hanuman, servant of Rama. Here is his ring, with his name upon it.", "माता, मैं श्रीराम का सेवक हनुमान हूँ। यह उनकी अँगूठी है, जिस पर उनका नाम अंकित है।"),
          ("Sita", "His ring... It is as if I see him again. Is he well? Does he think of me?", "उनकी अँगूठी... मानो उन्हें ही देख लिया। वे कुशल तो हैं? क्या मुझे याद करते हैं?"),
          ("Hanuman", "He hardly sleeps, and he hardly eats. He wakes saying your name.", "वे न ठीक से सोते हैं, न खाते हैं। आँख खुलती है, तो आपका ही नाम लेते हैं।")],
}
TALK5_2 = [
 ("Hanuman", "Sit on my back, mother. I will carry you to Rama this very day.", "माता, मेरी पीठ पर बैठिए। मैं आज ही आपको श्रीराम के पास ले चलूँगा।"),
 ("Sita", "No, my son. Rama himself must come, defeat Ravana, and take me home with honour.", "नहीं, पुत्र। श्रीराम स्वयं आएँ, रावण को जीतें, और मुझे सम्मान से ले जाएँ।"),
 ("Sita", "Take this jewel from my hair. Give it to him, and tell him I will live one month more.", "मेरी यह चूड़ामणि ले जाओ। उन्हें देना, और कहना कि मैं एक महीना और प्राण रखूँगी।")]
NEWS = [("Hanuman", "Seen! I have seen Sita. She is alive, she is true to you, and she sends you this jewel.", "देख आया हूँ! मैंने सीता माता को देखा है। वे जीवित हैं, आपकी ही राह देख रही हैं, और यह चूड़ामणि भेजी है।"),
        ("Rama", "Hanuman, you have done what no one else could. I have nothing to give you worthy of this, but my embrace.", "हनुमान, तुमने वह किया जो कोई और नहीं कर सकता था। इसके योग्य मेरे पास कुछ नहीं, बस यह आलिंगन है।")]

# ------------------------------------------------------------ Chapter 6
FILM6 = [
 S((50,24,150),(24,16,130),(0,2,90),(0,2,30), N, "With Sugriva's army behind him, Rama marched south to the shore of the great ocean.",
   "सुग्रीव की विशाल सेना के साथ श्रीराम दक्षिण में महासागर के तट की ओर चले।", sound="war_drums"),
 S((8,4,70),(5,3,62),(0,2,40),(0,2,-60), N, "Before them lay a hundred yojanas of water. Beyond it stood Lanka.",
   "सामने सौ योजन तक फैला जल था, और उसके पार लंका।"),
]
CH6 = [
 M("ch6_m01", "March to the sea", "सागर की ओर कूच", "Lead the army to the shore.", [
    G("REACH", "Lead the army through the pass", "सेना को घाटी से आगे ले चलो", "pass"),
    G("REACH", "Reach the shore of the ocean", "समुद्र के तट पर पहुँचो", "sea_shore", after=[
      ("Sugriva", "Here is the ocean, Rama. How shall so many cross it?", "यह रहा महासागर, राम। इतनी बड़ी सेना इसे कैसे पार करेगी?")])],
   outfit="exile",
   intro=[("Rama", "Hanuman has brought us hope. Sugriva, let the army march today, while the stars are good.", "हनुमान ने हमें आशा दी है। सुग्रीव, शुभ मुहूर्त है, आज ही सेना कूच करे।")]),
 M("ch6_m02", "Vibhishana comes", "विभीषण का आगमन", "Ravana's brother asks for shelter.", [
    G("WATCH", "Someone is coming across the sky", "आकाश से कोई आ रहा है"),
    G("TALK", "Ask Sugriva what he fears", "सुग्रीव से उनकी शंका पूछो", "sugriva"),
    G("TALK", "Ask Hanuman for his counsel", "हनुमान की सलाह लो", "hanuman"),
    G("TALK", "Welcome Vibhishana", "विभीषण का स्वागत करो", "vibhishana")],
   outfit="exile",
   film=[
    S((14,4,62),(10,3.4,58),(4,12,30),(0,3,42), N, "Across the water came a demon with four companions, and halted in the air above the shore.",
      "समुद्र पार से चार साथियों के साथ एक राक्षस आया, और तट के ऊपर आकाश में ठहर गया।", cues=["move vibhishana_air 4,14,20 0,2,42"], sound="wings"),
    S((3,3,47),(2,2.8,46),(0,2.6,42),(0,2.6,42), "Vibhishana", "I am Vibhishana, Ravana's younger brother. I told him to return Sita. He insulted me. I come to Rama for shelter.",
      "मैं रावण का छोटा भाई विभीषण हूँ। मैंने उससे सीता को लौटाने को कहा, तो उसने मेरा अपमान किया। मैं श्रीराम की शरण में आया हूँ।", fov=40)]),
 M("ch6_m03", "The ocean answers", "सागर का उत्तर", "Rama asks the sea for a way.", [
    G("REACH", "Go to the water's edge to pray", "प्रार्थना के लिए जल के पास जाओ", "prayer"),
    G("WATCH", "Wait for the ocean", "समुद्र की प्रतीक्षा करो")],
   outfit="exile",
   film=[
    S((10,3,40),(8,2.8,36),(0,1.8,27),(0,1.8,27), N, "For three nights Rama lay on sacred grass beside the sea, and waited. The ocean gave no answer.",
      "तीन रात तक श्रीराम तट पर कुश बिछाकर सागर से मार्ग माँगते रहे। सागर ने कोई उत्तर नहीं दिया।", shade=NIGHT),
    S((4,2.6,31),(2.6,2.5,30),(0,2.2,26),(0,2.2,26), "Rama", "Gentleness is taken for weakness. Lakshmana, my bow! I will dry up the sea, and the army will walk across.",
      "कोमलता को लोग दुर्बलता समझते हैं। लक्ष्मण, मेरा धनुष लाओ! मैं सागर को सुखा दूँगा, और सेना पैदल पार जाएगी।", fov=38, sound="thunder", shade=[0.3,0.05,0.0,0.25]),
    S((16,6,44),(12,5,36),(0,2,0),(0,5,4), "Sagara", "Stay your arrow, Rama. I cannot leave my nature. But Nala, son of Vishwakarma, can build a bridge, and I will bear it.",
      "बाण रोक लीजिए, राम। मैं अपना स्वभाव नहीं छोड़ सकता। पर विश्वकर्मा के पुत्र नल सेतु बना सकते हैं, और मैं उसे धारण करूँगा।", cues=["show sagara_film", "move sagara_film 0,-6,6 0,0.5,8", "burst 0,3,8"], sound="thunder"),
    S((-6,3,36),(-5,2.8,35),(-3,2.2,30),(-3,2.2,30), "Nala", "My father gave me this skill. Bring me trees and rocks, my lord, and we will begin today.",
      "यह कला मुझे पिता से मिली है। प्रभु, वृक्ष और शिलाएँ मँगाइए, हम आज ही काम आरंभ करेंगे।", fov=40, cues=["hide sagara_film"])]),
 M("ch6_m04", "Stones and trees", "पत्थर और पेड़", "Gather what Nala needs.", [
    G("COLLECT", "Gather rocks for Nala", "नल के लिए शिलाएँ इकट्ठी करो", "boulder", 6),
    G("COLLECT", "Bring the trunks of fallen trees", "गिरे पेड़ों के तने लाओ", "trunk", 4, after=[
      ("Nala", "This is enough to begin. The whole army is carrying now.", "शुरू करने के लिए इतना बहुत है। अब तो पूरी सेना ढो रही है।")])],
   outfit="exile",
   intro=[("Nala", "Sal and ashwakarna trees, bamboo, and rocks as big as elephants. We need them all.", "साल और अश्वकर्ण के वृक्ष, बाँस, और हाथी जितनी बड़ी शिलाएँ। सब चाहिए।")]),
 M("ch6_m05", "Building the bridge", "सेतु निर्माण", "Lay the bridge across the sea.", [
    G("COLLECT", "Carry stones from the pile to the end of the bridge", "ढेर से पत्थर उठाकर सेतु के सिरे तक पहुँचाओ", "bridge_part", 6, after=[
      ("Narrator", "On the first day they laid fourteen yojanas. In five days, the bridge touched Lanka.", "पहले दिन चौदह योजन सेतु बना। पाँच दिनों में वह लंका के तट को छू गया।"),
      ("Nala", "It is done, lord. A road across the ocean.", "सेतु तैयार है, प्रभु। समुद्र पर एक राजमार्ग।")])],
   outfit="exile",
   intro=[("Nala", "Measure with the cords! Keep the line straight!", "डोरी से नापो! पंक्ति सीधी रखो!")]),
 M("ch6_m06", "Crossing to Lanka", "लंका की ओर", "Lead the army across.", [
    G("REACH", "Walk the bridge to the middle of the sea", "सेतु पर चलकर समुद्र के बीच पहुँचो", "mid_sea", after=[
      ("Lakshmana", "Look, brother. The army covers the bridge from shore to shore.", "देखिए भैया, एक तट से दूसरे तट तक सेतु सेना से भर गया है।")]),
    G("REACH", "Step onto the shore of Lanka", "लंका के तट पर कदम रखो", "lanka_beach"),
    G("WATCH", "Look upon Lanka", "लंका को देखो")],
   outfit="exile",
   intro=[("Sugriva", "Ride on Hanuman, Rama, and let Lakshmana ride on Angada.", "राम, आप हनुमान के कंधे पर चलिए, और लक्ष्मण अंगद पर।"),
          ("Rama", "Not yet. Today I will walk on the bridge my friends have built.", "अभी नहीं। आज मैं अपने मित्रों के बनाए सेतु पर पैदल चलूँगा।")],
   film=[
    S((20,9,-96),(10,7,-104),(0,3,-110),(0,4,-136), N, "So the army of the vanaras crossed the ocean, and its roar was louder than the waves.",
      "इस प्रकार वानर सेना सागर पार कर गई, और उसका जयघोष लहरों से भी ऊँचा था।", sound="war_cry"),
    S((3,2.8,-100),(2,2.7,-101),(0,2.6,-106),(0,2.6,-106), "Rama", "There is Lanka, Lakshmana. Somewhere within it, Sita is waiting. The time has come.",
      "वह रही लंका, लक्ष्मण। उसी में कहीं सीता राह देख रही हैं। अब समय आ गया है।", fov=40)]),
]
TALK6 = {
 "sugriva": [("Sugriva", "He is a demon, and Ravana's own brother. He may be a spy. Do not trust him, Rama.", "वह राक्षस है, और रावण का सगा भाई। भेदिया भी हो सकता है। उस पर विश्वास मत कीजिए, राम।")],
 "hanuman": [("Hanuman", "I saw him in Lanka, lord. He spoke for a messenger's life. His face is open. I say, accept him.", "प्रभु, मैंने उन्हें लंका में देखा है। उन्होंने दूत के प्राणों के लिए आवाज़ उठाई थी। उनका मुख निष्कपट है। उन्हें अपनाइए।")],
 "vibhishana": [("Rama", "Whoever comes to me once and says, I am yours, I give him safety. That is my vow. Come, Vibhishana.", "जो एक बार भी आकर कहे, मैं आपका हूँ, उसे मैं अभय देता हूँ। यह मेरा व्रत है। आओ, विभीषण।"),
                ("Vibhishana", "I have left my home and my wealth. My life is in your hands now.", "मैं घर और धन सब छोड़ आया हूँ। अब मेरा जीवन आपके हाथों में है।")],
}
CHAPTERS = {
 5: dict(title="Hanuman's Journey to Lanka", place="The ocean and Lanka", summary="Play as Hanuman and find Sita.", color="d2691e",
         level="res://scenes/levels/chapter_5_lanka.tscn", missions=CH5, film=FILM5, talk=TALK5),
 6: dict(title="The Construction of Ram Setu", place="The sea shore", summary="Build the bridge together.", color="3f86a0",
         level="res://scenes/levels/chapter_6_setu.tscn", missions=CH6, film=FILM6, talk=TALK6),
}
# Lines outside goals that are attached by name.
EXTRA = {}
TALK5["rama_waits"] = NEWS

LINES = []
def add(id, line):
    LINES.append((id, line[0], line[1], line[2])); return f"{line[0]}|{line[1]}|{id}"

def build(chapters):
    out = {}
    for n, c in chapters.items():
        film = []
        for i, s in enumerate(c["film"]):
            add(f"ch{n}_film_{i+1}", s["line"]); film.append(dict(s, voice=f"ch{n}_film_{i+1}"))
        missions = []
        for m in c["missions"]:
            goals = []
            for i, g in enumerate(m["goals"]):
                after = EXTRA.get((m["id"], i+1), g["after"])
                kind = "WATCH" if False else g["kind"]
                if kind == "WATCH_TALK":   # Sita's answer is said at once, without a second meeting.
                    continue
                goals.append(dict(g, after=[add(f'{m["id"]}_step{i+1}_{k+1}', l) for k, l in enumerate(after)]))
            if m["id"] == "ch5_m05":
                goals[-1]["after"] = [add(f"ch5_m05_step3_{k+1}", l) for k, l in enumerate(TALK5_2)]
            shots = None
            if m["film"]:
                shots = []
                for i, s in enumerate(m["film"]):
                    add(f'{m["id"]}_film_{i+1}', s["line"]); shots.append(dict(s, voice=f'{m["id"]}_film_{i+1}'))
            missions.append(dict(m, goals=goals, film=shots,
                intro=[add(f'{m["id"]}_intro_{k+1}', l) for k, l in enumerate(m["intro"])]))
        talk = {who: [add(f"ch{n}_{who}_{k+1}", l) for k, l in enumerate(lines)] for who, lines in c["talk"].items()}
        out[n] = dict(c, missions=missions, film=film, talk=talk)
    return out

DATA = build(CHAPTERS)

def write_json():
    import story_7_8  # adds Chapters 7 and 8 to DATA
    import story_bal  # and Chapters 9 and 10
    import story_bal2  # and 11 and 12
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "chapters_5_6.json"), "w", encoding="utf-8") as f:
        json.dump(DATA, f, ensure_ascii=False, indent=1)
