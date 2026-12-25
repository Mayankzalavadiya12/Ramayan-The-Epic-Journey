"""The voice of every speaker. mix: Kokoro voices and how much of each.
pitch below 1 is deeper. speed below 1 is slower. room is a little echo."""
CAST = {
 "Narrator":        dict(hi=dict(mix=dict(hm_omega=.75, bm_lewis=.25), pitch=.93, speed=.86), en=dict(mix=dict(bm_george=.6, hm_omega=.2, bm_lewis=.2), pitch=.95, speed=.88), room=.16),
 "Rama":            dict(hi=dict(mix=dict(hm_psi=.85, am_michael=.15), pitch=.97, speed=.90), en=dict(mix=dict(am_michael=.65, hm_psi=.35), pitch=.99, speed=.90), room=.05),
 "Lakshmana":       dict(hi=dict(mix=dict(hm_psi=.6, am_fenrir=.4), pitch=1.07, speed=1.02), en=dict(mix=dict(am_fenrir=.7, hm_psi=.3), pitch=1.05, speed=1.0), room=.05),
 "Sita":            dict(hi=dict(mix=dict(hf_alpha=.85, af_heart=.15), pitch=1.02, speed=.92), en=dict(mix=dict(af_heart=.75, hf_alpha=.25), pitch=1.02, speed=.92), room=.05),
 "King Dasharatha": dict(hi=dict(mix=dict(hm_omega=.7, am_onyx=.3), pitch=.90, speed=.82), en=dict(mix=dict(bm_lewis=.55, bm_george=.25, hm_omega=.2), pitch=.97, speed=.83), room=.10),
 "Kaikeyi":         dict(hi=dict(mix=dict(hf_beta=.85, bf_emma=.15), pitch=.95, speed=.90), en=dict(mix=dict(bf_emma=.7, hf_beta=.3), pitch=.95, speed=.90), room=.10),
 "Bharata":         dict(hi=dict(mix=dict(hm_omega=.5, hm_psi=.5), pitch=1.04, speed=.90), en=dict(mix=dict(bm_daniel=.65, hm_omega=.35), pitch=1.04, speed=.90), room=.05),
 "Sumantra":        dict(hi=dict(mix=dict(hm_omega=.7, bm_fable=.3), pitch=.99, speed=.96), en=dict(mix=dict(bm_fable=.65, hm_omega=.35), pitch=1.0, speed=.95), room=.05),
 "Flower seller":   dict(hi=dict(mix=dict(hf_beta=.6, hf_alpha=.4), pitch=1.09, speed=.98), en=dict(mix=dict(af_bella=.6, hf_beta=.4), pitch=1.07, speed=.96), room=.03),
 "Merchant":        dict(hi=dict(mix=dict(hm_omega=.6, am_echo=.4), pitch=1.03, speed=1.0), en=dict(mix=dict(am_echo=.6, hm_omega=.4), pitch=1.0, speed=.98), room=.03),
 "City guard":      dict(hi=dict(mix=dict(hm_psi=.5, am_onyx=.5), pitch=1.0, speed=1.0), en=dict(mix=dict(am_eric=.6, hm_psi=.4), pitch=.95, speed=.98), room=.03),
 "Temple sage":     dict(hi=dict(mix=dict(hm_omega=.8, bm_fable=.2), pitch=.89, speed=.82), en=dict(mix=dict(bm_fable=.5, hm_omega=.3, bm_lewis=.2), pitch=.95, speed=.82), room=.12),
 "Sage":            dict(hi=dict(mix=dict(hm_psi=.8, bm_george=.2), pitch=.90, speed=.90), en=dict(mix=dict(bm_george=.6, hm_psi=.4), pitch=.92, speed=.88), room=.08),
 "Guha":            dict(hi=dict(mix=dict(hm_omega=.5, am_fenrir=.5), pitch=.94, speed=1.0), en=dict(mix=dict(am_fenrir=.6, hm_omega=.4), pitch=.92, speed=.96), room=.04),
 "Viradha":         dict(hi=dict(mix=dict(hm_omega=.6, am_onyx=.4), pitch=.74, speed=1.05), en=dict(mix=dict(am_onyx=.6, hm_omega=.4), pitch=.78, speed=1.02), room=.22, growl=.35),
 "Agastya":         dict(hi=dict(mix=dict(hm_omega=.6, bm_lewis=.4), pitch=.86, speed=.84), en=dict(mix=dict(bm_lewis=.6, hm_omega=.2, bm_george=.2), pitch=.93, speed=.84), room=.14),
 "Hanuman":         dict(hi=dict(mix=dict(hm_psi=.5, am_fenrir=.5), pitch=.92, speed=1.0), en=dict(mix=dict(am_fenrir=.65, hm_psi=.35), pitch=.92, speed=.98), room=.08),
 "Young monk":      dict(hi=dict(mix=dict(hm_psi=.55, am_fenrir=.45), pitch=1.0, speed=.98), en=dict(mix=dict(am_fenrir=.65, hm_psi=.35), pitch=1.0, speed=.97), room=.05),
 "Sugriva":         dict(hi=dict(mix=dict(hm_omega=.55, am_michael=.45), pitch=.97, speed=1.02), en=dict(mix=dict(am_michael=.6, hm_omega=.4), pitch=.96, speed=1.0), room=.07, growl=.05),
 "Vali":            dict(hi=dict(mix=dict(hm_omega=.6, am_onyx=.4), pitch=.83, speed=.96), en=dict(mix=dict(am_onyx=.55, hm_omega=.25, am_michael=.2), pitch=.85, speed=.96), room=.14, growl=.14),
 "Angada":          dict(hi=dict(mix=dict(hm_psi=.6, am_michael=.4), pitch=1.12, speed=1.02), en=dict(mix=dict(am_michael=.6, hm_psi=.4), pitch=1.10, speed=1.0), room=.06),
 "Nila":            dict(hi=dict(mix=dict(hm_psi=.4, am_onyx=.6), pitch=.95, speed=1.03), en=dict(mix=dict(am_onyx=.5, am_fenrir=.5), pitch=.95, speed=1.02), room=.07, growl=.05),
 "Jambavan":        dict(hi=dict(mix=dict(hm_omega=.6, am_onyx=.4), pitch=.80, speed=.86), en=dict(mix=dict(bm_george=.5, bm_lewis=.3, hm_omega=.2), pitch=.82, speed=.86), room=.10, growl=.12),
 "Jatayu":          dict(hi=dict(mix=dict(hm_omega=.75, am_onyx=.25), pitch=.82, speed=.84), en=dict(mix=dict(bm_george=.5, bm_lewis=.3, hm_omega=.2), pitch=.86, speed=.84), room=.10, growl=.10),
 "Shurpanakha":     dict(hi=dict(mix=dict(hf_beta=.8, af_bella=.2), pitch=.86, speed=1.02), en=dict(mix=dict(af_bella=.5, bf_emma=.3, hf_beta=.2), pitch=.86, speed=1.0), room=.14, growl=.22),
 "Khara":           dict(hi=dict(mix=dict(hm_psi=.55, am_onyx=.45), pitch=.78, speed=1.05), en=dict(mix=dict(am_onyx=.5, am_fenrir=.3, hm_psi=.2), pitch=.80, speed=1.02), room=.18, growl=.28),
 # Maricha copies the voice of Rama.
 "Maricha":         dict(hi=dict(mix=dict(hm_psi=.85, am_michael=.15), pitch=.93, speed=.82), en=dict(mix=dict(am_michael=.65, hm_psi=.35), pitch=.95, speed=.82), room=.32),
 "Wandering sage":  dict(hi=dict(mix=dict(hm_omega=.6, am_onyx=.4), pitch=.93, speed=.86), en=dict(mix=dict(am_onyx=.4, bm_lewis=.4, hm_omega=.2), pitch=.97, speed=.86), room=.06),
 "Kabandha":        dict(hi=dict(mix=dict(hm_omega=.5, am_onyx=.5), pitch=.70, speed=1.05), en=dict(mix=dict(am_onyx=.7, hm_omega=.3), pitch=.72, speed=1.02), room=.28, growl=.40),
 "Shabari":         dict(hi=dict(mix=dict(hf_beta=.7, hf_alpha=.3), pitch=.94, speed=.80), en=dict(mix=dict(bf_emma=.55, hf_beta=.45), pitch=.95, speed=.80), room=.05),
 "Ravana":          dict(hi=dict(mix=dict(hm_omega=.55, am_onyx=.45), pitch=.82, speed=.90), en=dict(mix=dict(am_onyx=.55, bm_lewis=.25, hm_omega=.2), pitch=.88, speed=.90), room=.25, growl=.12),
}
# How English voices say the names.
NAMES = {
 "Rama":"ɹˈɑːmə","Ayodhya":"əjˈoʊdjɑː","Sita":"sˈiːtɑː","Lakshmana":"lˈʌkʃmənə","Dasharatha":"dˈʌʃəɹˌʌtə","Kaikeyi":"kaɪkˈeɪji","Bharata":"bˈʌɹətə",
 "Kosala":"kˈoʊsələ","Sarayu":"sˈʌɹəjuː","Guha":"ɡˈuːhɑː","Nishadas":"nɪʃˈɑːdəz","gandharva":"ɡəndˈɑːɹvə","Agni":"ˈʌɡni","Dharma":"dˈɑːɹmə","dharma":"dˈɑːɹmə",
 "Jatayu":"dʒətˈɑːjuː","Shurpanakha":"ʃˌʊɹpənˈʌkʰɑː","Khara":"kʰˈʌɹə","Maricha":"mɑːɹˈiːtʃə","Kabandha":"kəbˈʌndʰə","Shabari":"ʃˈʌbəɹi","Janaka":"dʒˈʌnəkə",
 "Vali":"vˈɑːli","Angada":"ˈʌŋɡədə","Nila":"nˈiːlə","Dundubhi":"dˈʊndʊbi","Kishkindha":"kɪʃkˈɪndʰə","Tara":"tˈɑːɹɑː","sala":"sˈɑːlə","Vedas":"vˈeɪdəz","Pampa":"pˈʌmpɑː","Sugriva":"suːɡɹˈiːvə","Rishyamukha":"ɹˌɪʃjəmˈuːkʰə","vanaras":"vˈɑːnəɹəz","vanara":"vˈɑːnəɹə",
 "ashram":"ˈɑːʃɹəm","Panchavati":"pˌʌntʃəvˈʌti","Godavari":"ɡoʊdˈɑːvəɹi","Ravana":"ɹˈɑːvənə","Hanuman":"hˈʌnʊmɑːn","Lanka":"lˈʌŋkɑː",
}
