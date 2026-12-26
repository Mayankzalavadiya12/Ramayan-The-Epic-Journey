"""Chapters 7 and 8, after the Yuddha Kanda of Valmiki. Same form as story_5_6.py."""
from story_5_6 import G, S, M, N, NIGHT, DATA, build

A8 = "res://scenes/levels/chapter_8_ayodhya.tscn"

# ------------------------------------------------------------ Chapter 7
FILM7 = [
 S((40,22,130),(20,14,110),(0,3,40),(0,5,-40), N, "The army of the vanaras closed around Lanka on every side. Inside, Ravana made ready for war.",
   "वानर सेना ने लंका को चारों ओर से घेर लिया। भीतर रावण युद्ध की तैयारी करने लगा।", sound="war_drums"),
 S((5,3,96),(3,2.8,93),(0,2.2,86),(0,2.2,86), "Rama", "Before the first arrow flies, let one more chance for peace be given. Angada, go to Ravana.",
   "पहला बाण चलने से पहले शांति का एक अवसर और दिया जाए। अंगद, तुम रावण के पास जाओ।", fov=40),
]
CH7 = [
 M("ch7_m01", "Angada's message", "अंगद का संदेश", "A last offer of peace.", [
    G("REACH", "Walk into Lanka as Rama's envoy", "श्रीराम के दूत बनकर लंका में जाओ", "ravana_hall"),
    G("TALK", "Give Ravana the message", "रावण को संदेश सुनाओ", "ravana_throne"),
    G("DEFEAT", "Throw off Ravana's guards", "रावण के सैनिकों को झटक दो", "", 4),
    G("REACH", "Return to Rama", "श्रीराम के पास लौटो", "camp", after=[
      ("Angada", "He will not return her, my lord. He chooses war.", "प्रभु, वह सीता माता को नहीं लौटाएगा। उसने युद्ध चुना है।"),
      ("Rama", "Then let it begin. Spare those who lay down their weapons.", "तो युद्ध आरंभ हो। जो शस्त्र डाल दे, उसे अभय दिया जाए।")])],
   outfit="angada",
   intro=[("Angada", "I am Angada, son of Vali. Ravana will remember my father, and he will hear me.", "मैं वालिपुत्र अंगद हूँ। रावण को मेरे पिता याद होंगे, और आज वह मेरी बात भी सुनेगा।")]),
 M("ch7_m02", "The gates of Lanka", "लंका के द्वार", "Lead the army to the city gate.", [
    G("DEFEAT", "Break the first ranks of Lanka", "लंका की पहली पंक्ति को तोड़ो", "", 10),
    G("DEFEAT", "Defeat Dhumraksha at the gate", "द्वार पर धूम्राक्ष को हराओ", "dhumraksha", after=[
      ("Sugriva", "The gate is ours! Forward, vanaras!", "द्वार हमारा हुआ! आगे बढ़ो, वानरो!")])],
   outfit="hanuman",
   intro=[("Sugriva", "Trees and rocks in every hand! Today Lanka will hear us.", "हर हाथ में वृक्ष और शिलाएँ उठा लो! आज लंका हमारी हुंकार सुनेगी।")]),
 M("ch7_m03", "Kumbhakarna", "कुम्भकर्ण", "Face the giant.", [
    G("WATCH", "The ground shakes", "धरती काँप रही है"),
    G("DEFEAT", "Stop Kumbhakarna", "कुम्भकर्ण को रोको", "kumbhakarna", after=[
      ("Rama", "He stood by his brother, though he knew his brother was wrong. Honour him.", "भाई को गलत जानते हुए भी उसने भाई का साथ निभाया। उसका सम्मान करो।")])],
   outfit="exile",
   film=[
    S((14,5,6),(10,4,10),(0,5,-22),(0,6,-18), N, "Ravana woke his brother Kumbhakarna, the giant who sleeps for months together.",
      "रावण ने अपने भाई कुम्भकर्ण को जगाया, वह महाकाय जो महीनों सोता रहता है।", cues=["move kumbhakarna_film 0,1,-44 0,1,-18"], sound="roar"),
    S((5,4,-8),(4,4.5,-9),(0,5.5,-18),(0,5.5,-18), "Kumbhakarna", "Brother, you did a wrong thing, and I told you so. But I will not leave you. I go to fight.",
      "भैया, आपने अधर्म किया है, और मैंने आपसे यही कहा था। पर मैं आपको छोड़ूँगा नहीं। मैं युद्ध में जाता हूँ।", fov=45)]),
 M("ch7_m04", "The mountain of herbs", "संजीवनी पर्वत", "Bring the healing herbs in time.", [
    G("WATCH", "Night on the battlefield", "रणभूमि में रात"),
    G("REACH", "Fly to the mountain of herbs", "उड़कर औषधि पर्वत पर पहुँचो", "herb_peak"),
    G("COLLECT", "Find the four healing herbs", "चारों औषधियाँ खोजो", "herb", 4, after=[
      ("Hanuman", "They hide their light, and there is no time. I will carry the whole peak!", "औषधियाँ अपना तेज छिपा रही हैं, और समय नहीं है। मैं पूरा शिखर ही उठा ले चलता हूँ!")]),
    G("REACH", "Carry the peak back to the camp", "पर्वत को शिविर तक ले चलो", "camp", after=[
      ("Narrator", "At the scent of the herbs, Lakshmana and the fallen vanaras rose as if from sleep.", "औषधियों की सुगंध पाते ही लक्ष्मण और घायल वानर ऐसे उठ बैठे, जैसे नींद से जागे हों।")])],
   outfit="hanuman",
   film=[
    S((14,7,104),(10,5,100),(0,1,88),(0,1,88), N, "From behind the clouds Indrajit loosed the weapon of Brahma, and the field fell silent.",
      "बादलों में छिपकर इन्द्रजीत ने ब्रह्मास्त्र चलाया, और रणभूमि शांत हो गई।", sound="thunder", shade=NIGHT),
    S((3,2.6,92),(2.4,2.5,91),(0,2,86),(0,2,86), "Jambavan", "Hanuman, fly to the Himalaya. Between Rishabha and Kailasa stands a peak of healing herbs. Go!",
      "हनुमान, हिमालय जाओ। ऋषभ और कैलास के बीच औषधियों का पर्वत है। शीघ्र जाओ!", fov=40, shade=NIGHT)]),
 M("ch7_m05", "Lakshmana and Indrajit", "लक्ष्मण और इन्द्रजीत", "Stop the sacrifice at Nikumbhila.", [
    G("REACH", "Go to the grove of Nikumbhila", "निकुम्भिला के उपवन में जाओ", "nikumbhila", after=[
      ("Vibhishana", "If he finishes this sacrifice, no one can defeat him. Stop it now.", "यदि उसका यह यज्ञ पूरा हो गया, तो उसे कोई नहीं हरा सकेगा। इसे अभी रोको।")]),
    G("DEFEAT", "Break the guard around the sacrifice", "यज्ञ के पहरेदारों को हराओ", "", 6),
    G("DEFEAT", "Defeat Indrajit", "इन्द्रजीत को हराओ", "indrajit", after=[
      ("Lakshmana", "If Rama is true to dharma, let this arrow not fail.", "यदि श्रीराम धर्म पर अडिग हैं, तो यह बाण व्यर्थ न जाए।"),
      ("Narrator", "So fell Indrajit, the greatest warrior of Lanka.", "इस प्रकार लंका का सबसे बड़ा योद्धा इन्द्रजीत गिर गया।")])],
   outfit="lakshmana",
   intro=[("Lakshmana", "Brother, give me leave. I will not return while Indrajit fights.", "भैया, मुझे आज्ञा दीजिए। इन्द्रजीत को जीते बिना मैं नहीं लौटूँगा।")]),
 M("ch7_m06", "Rama and Ravana", "राम-रावण युद्ध", "The final battle.", [
    G("WATCH", "Ravana comes to the field", "रावण रणभूमि में आता है"),
    G("DEFEAT", "Fight Ravana", "रावण से युद्ध करो", "ravana"),
    G("WATCH", "The arrow of Brahma", "ब्रह्मास्त्र")],
   outfit="exile",
   film=[
    S((12,5,14),(9,4,16),(0,3,-8),(0,3,-8), N, "At last Ravana himself drove out. From heaven Indra sent Rama his chariot, with Matali to drive it.",
      "अंत में रावण स्वयं रण में उतरा। स्वर्ग से इन्द्र ने अपना रथ भेजा, जिसके सारथी मातलि थे।", sound="war_cry"),
    S((4,3,36),(3,2.8,35),(0,2.2,30),(0,2.2,30), "Agastya", "Rama, praise the Sun, who gives life to all. With the Aditya Hridayam in your heart, you will win.",
      "राम, सबके प्राणदाता सूर्यदेव की स्तुति करो। आदित्य हृदय स्तोत्र मन में रखो, विजय तुम्हारी होगी।", fov=40),
    S((4,3.4,0),(3,3.2,-2),(0,3,-8),(0,3,-8), "Ravana", "So the hermit comes to die. Today I will pay you for all my fallen.", "तो वनवासी मरने आया है। आज अपने हर वीर का बदला लूँगा।", fov=44, sound="roar")]),
]
# The last film of the war is a mission film too, played at its third step.
FINAL7 = [
 S((6,3,4),(4,2.8,2),(0,2.6,-8),(0,2.6,-8), "Matali", "Cut off his heads, and they grow again. Use the weapon of Brahma, lord. His hour has come.",
   "उसके सिर काटो, तो वे फिर उग आते हैं। प्रभु, ब्रह्मास्त्र चलाइए। उसका काल आ गया है।", fov=44),
 S((8,4,16),(6,3.4,12),(0,2.5,-8),(0,2,-8), N, "Rama set the blazing arrow to his bow. It flew like thunder, and pierced the heart of Ravana.",
   "राम ने दहकता बाण धनुष पर चढ़ाया। वह वज्र की तरह छूटा, और रावण का हृदय भेद गया।", cues=["burst 0,3,-8", "clip ravana_end Death01 0.6"], sound="astra"),
 S((-5,3,2),(-6,4,6),(0,1.4,-8),(0,1.4,-8), "Rama", "Vibhishana, enmity ends with death. Give your brother the rites a king deserves.",
   "विभीषण, वैर मृत्यु के साथ समाप्त हो जाता है। अपने भाई का राजोचित अंतिम संस्कार करो।", fov=44),
]
TALK7 = {
 "ravana_throne": [("Angada", "Rama says: return Sita with honour, and you may yet live. Refuse, and Vibhishana will rule Lanka.",
                    "श्रीराम का संदेश है: सीता को आदर सहित लौटा दो, तो प्राण बच सकते हैं। नहीं तो लंका पर विभीषण राज करेंगे।"),
                   ("Ravana", "A monkey gives me orders? Seize him!", "एक वानर मुझे आदेश देता है? पकड़ लो इसे!")],
}

# ------------------------------------------------------------ Chapter 8
FILM8 = [
 S((24,10,116),(14,7,106),(0,3,86),(0,3,70), N, "The war was over. Vibhishana was crowned king of Lanka, and Hanuman ran to give Sita the news.",
   "युद्ध समाप्त हुआ। विभीषण लंका के राजा बने, और हनुमान सीता को समाचार देने दौड़े।", sound="conch"),
]
CH8 = [
 M("ch8_m01", "Meeting Sita again", "सीता से पुनर्मिलन", "The long separation ends.", [
    G("TALK", "Speak with King Vibhishana", "राजा विभीषण से बात करो", "vibhishana"),
    G("WATCH", "Sita is brought to Rama", "सीता को राम के पास लाया जाता है")],
   outfit="exile",
   film=[
    S((8,4,94),(6,3.4,92),(0,2,82),(0,2,82), N, "Sita came before Rama. Because the world might doubt her, she entered the fire with a fearless heart.",
      "सीता राम के सामने आईं। संसार कोई संदेह न करे, इसलिए उन्होंने निर्भय होकर अग्नि में प्रवेश किया।", cues=["move sita_film 0,1,70 0,1,80"]),
    S((4,3,88),(3,2.8,86),(0,2.4,80),(0,2.6,80), "Agni", "Here is your Sita, Rama, pure in thought, word and deed. No fire can touch her.",
      "राम, यह रही तुम्हारी सीता, मन, वचन और कर्म से पवित्र। अग्नि इन्हें छू भी नहीं सकती।", fov=42, cues=["show agni_film", "burst 0,2,80"], sound="bell"),
    S((3,2.6,86),(2.4,2.5,85),(0,2.2,80),(0,2.2,80), "Rama", "I never doubted her. Now the whole world knows what I knew.", "मुझे इन पर कभी संदेह नहीं था। अब सारा संसार भी वही जानता है, जो मैं जानता था।", fov=36, cues=["hide agni_film"])]),
 M("ch8_m02", "The Pushpaka Vimana", "पुष्पक विमान", "See the whole journey from above.", [
    G("REACH", "Fly over the bridge to the sea", "विमान से सेतु के ऊपर उड़ो", "view_setu", after=[
      ("Rama", "Look, Sita. There is the bridge Nala built for your sake.", "देखो सीता, वह सेतु जो नल ने तुम्हारे लिए बनाया।")]),
    G("REACH", "Fly over Kishkindha", "किष्किन्धा के ऊपर से गुज़रो", "view_hills", after=[
      ("Rama", "That is Kishkindha, where I found Sugriva, and the truest of friends.", "वह किष्किन्धा है, जहाँ मुझे सुग्रीव मिले, और सच्चे मित्र।")]),
    G("REACH", "Fly over Panchavati", "पंचवटी के ऊपर से गुज़रो", "view_hut", after=[
      ("Sita", "Our little hut by the Godavari. How far we have come.", "गोदावरी के तट पर हमारी वह छोटी कुटिया। हम कितनी दूर आ गए।")])],
   outfit="exile",
   intro=[("Vibhishana", "The Pushpaka flies wherever you wish, lord. It will carry you home today.", "प्रभु, पुष्पक विमान इच्छा के अनुसार चलता है। यह आज ही आपको घर पहुँचा देगा।")]),
 M("ch8_m03", "Bharata's wait", "भरत की प्रतीक्षा", "The brothers meet again.", [
    G("TALK", "Send Hanuman's news to Bharata: go to Nandigrama", "नन्दिग्राम जाकर भरत से मिलो", "bharata", after=[
      ("Narrator", "Bharata placed the sandals before his brother's feet, and gave back the kingdom he had only guarded.", "भरत ने पादुकाएँ भाई के चरणों में रख दीं, और वह राज्य लौटा दिया जिसकी वे केवल रक्षा कर रहे थे।")])],
   outfit="exile", level=A8,
   intro=[("Hanuman", "Lord, I flew ahead. Bharata has counted every day of fourteen years.", "प्रभु, मैं पहले ही हो आया। भरत ने चौदह वर्ष का एक-एक दिन गिना है।")]),
 M("ch8_m04", "City of lamps", "दीपों की नगरी", "Light the lamps of Ayodhya.", [
    G("LIGHT", "Light the lamps along the royal road", "राजमार्ग के दीप जलाओ", "diya", 10, after=[
      ("Sumantra", "Every house has answered. Ayodhya shines brighter than the stars.", "हर घर ने उत्तर दिया है। अयोध्या तारों से भी अधिक जगमगा रही है।")])],
   outfit="royal", level=A8,
   intro=[("Sumantra", "For fourteen years these lamps were dark. Will you light the first of them, prince?", "चौदह वर्ष तक ये दीप अँधेरे रहे। राजकुमार, पहले दीप आप जलाएँगे?")]),
 M("ch8_m05", "The coronation", "राज्याभिषेक", "Rama is crowned king of Ayodhya.", [
    G("WATCH", "The coronation", "राज्याभिषेक"),
    G("TALK", "Speak with Hanuman", "हनुमान से बात करो", "hanuman", after=[
      ("Narrator", "Rama ruled long and justly, and no one in his kingdom knew want or fear. Jai Shri Ram.", "श्रीराम ने दीर्घकाल तक न्याय से राज किया, और उनके राज्य में किसी को अभाव या भय न रहा। जय श्री राम।")])],
   outfit="royal", level=A8,
   film=[
    S((10,8,-20),(6,5,-28),(0,3,-40),(0,2.5,-40), N, "On an auspicious day, the sage Vasishtha placed the crown of Ikshvaku on Rama's head.",
      "शुभ दिन पर महर्षि वसिष्ठ ने श्रीराम के मस्तक पर इक्ष्वाकु वंश का मुकुट रखा।", sound="conch", cues=["burst 0,4,-40"]),
    S((0.5,3,-34.6),(0.3,2.9,-35.4),(0,2.5,-40),(0,2.5,-40), "Vasishtha", "Rule in dharma, king of Ayodhya, and may your name live as long as the mountains.",
      "धर्म से राज करो, अयोध्यापति। जब तक पर्वत रहें, तुम्हारा नाम अमर रहे।", fov=40, sound="bell"),
    S((-6,3.6,-25),(-8,5,-19),(0,2,-38),(0,3,-42), N, "Sita gave her necklace of pearls to Hanuman, who had brought her hope in her darkest hour.",
      "सीता ने अपना मोतियों का हार हनुमान को दिया, जिन्होंने सबसे अँधेरी घड़ी में उन्हें आशा दी थी।")]),
]
TALK8 = {
 "vibhishana": [("Vibhishana", "All Lanka is at your feet, lord. Rest here, and let me serve you.", "प्रभु, सारी लंका आपके चरणों में है। कुछ दिन ठहरिए, और सेवा का अवसर दीजिए।"),
                ("Rama", "Rule it with justice, my friend. Fourteen years end soon, and Bharata is waiting.", "मित्र, धर्म से राज करो। चौदह वर्ष पूरे होने को हैं, और भरत राह देख रहा है।")],
 "bharata": [("Bharata", "Brother! If you had not come today, I would have walked into the fire.", "भैया! आज आप न आते, तो मैं अग्नि में प्रवेश कर जाता।"),
             ("Rama", "You ruled as a hermit, Bharata. No brother was ever greater.", "तुमने तपस्वी बनकर राज सँभाला, भरत। तुम-सा भाई कोई नहीं हुआ।")],
 "hanuman": [("Hanuman", "Lord, I ask only this: let me live as long as your story is told.", "प्रभु, बस इतना वर दीजिए कि जब तक आपकी कथा कही जाए, मैं जीवित रहूँ।"),
             ("Rama", "So be it. Where my story is told, you will be there.", "तथास्तु। जहाँ मेरी कथा होगी, वहाँ तुम रहोगे।")],
}
CHAPTERS = {
 7: dict(title="The Great War of Lanka", place="Lanka", summary="The greatest battles, and the victory of dharma.", color="a3231c",
         level="res://scenes/levels/chapter_7_war.tscn", missions=CH7, film=FILM7, talk=TALK7),
 8: dict(title="Return to Ayodhya", place="Ayodhya", summary="Lamps, joy and the coronation.", color="e0a526",
         level="res://scenes/levels/chapter_8_shore.tscn", missions=CH8, film=FILM8, talk=TALK8),
}
extra = build(CHAPTERS)
# The final film of Chapter 7 follows the duel: it is added to the last mission's film.
from story_5_6 import add
final = []
for i, s in enumerate(FINAL7):
    add(f"ch7_m06_final_{i+1}", s["line"]); final.append(dict(s, voice=f"ch7_m06_final_{i+1}"))
extra[7]["missions"][-1]["finale"] = final
DATA.update(extra)
