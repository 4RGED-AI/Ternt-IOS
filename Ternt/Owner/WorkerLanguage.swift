import AVFoundation
import CoreLocation
import MapKit
import SwiftUI
import UIKit

/// Languages the worker app can run in. Names are the ones a person looks for on the gate.
enum WorkerPhrase: String, CaseIterable {
    case choose, suggested, all, search, next
    case noTasks, noHome, done, undo, profile, home, homes
    case addPhoto, savingPhoto, you, appearance, language, logOut
    case couldNotSave, couldNotSavePhoto, ok, camera, retake, slide
    case photo, photoFail, system, light, dark
    case dashboard, community, noRequests, noRequestsIn
}

enum WorkerCopy {
    static func say(_ phrase: WorkerPhrase, _ code: String) -> String {
        let language = WorkerLanguage.canonical(code)
        if let line = lines[language]?[phrase.rawValue], !line.isEmpty { return line }
        return lines["en"]?[phrase.rawValue] ?? phrase.rawValue
    }

    private static let lines: [String: [String: String]] = [
        "en": pack([
            "Choose your language", "Suggested", "All languages", "Search", "Continue",
            "No tasks yet.", "No home yet.", "Done", "Undo", "Profile", "Home", "Homes",
            "Add photo", "Saving photo", "You", "Appearance", "Language", "Log out",
            "Could not save", "Could not save the photo", "OK",
            "A live photo is needed, and this phone has no camera.",
            "Retake", "Slide to submit", "Photo", "Could not load the photo.",
            "System", "Light", "Dark",
            "Dashboard", "Community", "No requests yet.", "No requests in %@ yet."
        ]),
        "hi": pack([
            "अपनी भाषा चुनें", "आपके लिए", "सभी भाषाएँ", "खोजें", "जारी रखें",
            "अभी कोई काम नहीं है।", "अभी कोई घर नहीं है।", "हो गया", "पूर्ववत", "प्रोफ़ाइल", "घर", "घर",
            "फ़ोटो जोड़ें", "फ़ोटो सहेजी जा रही है", "आप", "रूप", "भाषा", "लॉग आउट",
            "सहेजा नहीं जा सका", "फ़ोटो सहेजी नहीं जा सकी", "ठीक है",
            "अभी फ़ोटो चाहिए, और इस फ़ोन में कैमरा नहीं है।",
            "फिर से लें", "भेजने के लिए खिसकाएँ", "फ़ोटो", "फ़ोटो नहीं खुल सकी।",
            "सिस्टम", "हल्का", "गहरा",
            "डैशबोर्ड", "समुदाय", "अभी कोई अनुरोध नहीं है।", "%@ में अभी कोई अनुरोध नहीं है।"
        ]),
        "ta": pack([
            "உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்", "பரிந்துரை", "எல்லா மொழிகளும்", "தேடு", "தொடரவும்",
            "இன்னும் வேலை இல்லை.", "இன்னும் வீடு இல்லை.", "முடிந்தது", "செயல்தவிர்", "சுயவிவரம்", "வீடு", "வீடுகள்",
            "புகைப்படம் சேர்", "புகைப்படம் சேமிக்கிறது", "நீங்கள்", "தோற்றம்", "மொழி", "வெளியேறு",
            "சேமிக்க முடியவில்லை", "புகைப்படத்தைச் சேமிக்க முடியவில்லை", "சரி",
            "இப்போது புகைப்படம் தேவை. இந்தத் தொலைபேசியில் கேமரா இல்லை.",
            "மீண்டும் எடு", "அனுப்ப நகர்த்துங்கள்", "புகைப்படம்", "புகைப்படம் திறக்கவில்லை.",
            "சிஸ்டம்", "வெளிச்சம்", "இருட்டு",
            "டாஷ்போர்டு", "சமூகம்", "இன்னும் கோரிக்கைகள் இல்லை.", "%@ இல் இன்னும் கோரிக்கைகள் இல்லை."
        ]),
        "te": pack([
            "మీ భాషను ఎంచుకోండి", "సూచించినవి", "అన్ని భాషలు", "వెతకండి", "కొనసాగించండి",
            "ఇంకా పనులు లేవు.", "ఇంకా ఇల్లు లేదు.", "అయింది", "వెనక్కి", "ప్రొఫైల్", "ఇల్లు", "ఇళ్లు",
            "ఫోటో జోడించండి", "ఫోటో సేవ్ అవుతోంది", "మీరు", "రూపం", "భాష", "లాగ్ అవుట్",
            "సేవ్ కాలేదు", "ఫోటో సేవ్ కాలేదు", "సరే",
            "ఇప్పుడే ఫోటో కావాలి, ఈ ఫోన్‌లో కెమెరా లేదు.",
            "మళ్ళీ తీయండి", "పంపడానికి జరపండి", "ఫోటో", "ఫోటో తెరవలేదు.",
            "సిస్టమ్", "వెలుతురు", "చీకటి",
            "డాష్‌బోర్డ్", "సంఘం", "ఇంకా అభ్యర్థనలు లేవు.", "%@లో ఇంకా అభ్యర్థనలు లేవు."
        ]),
        "kn": pack([
            "ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ", "ಸೂಚಿಸಿದವು", "ಎಲ್ಲಾ ಭಾಷೆಗಳು", "ಹುಡುಕಿ", "ಮುಂದೆ",
            "ಇನ್ನೂ ಕೆಲಸವಿಲ್ಲ.", "ಇನ್ನೂ ಮನೆಯಿಲ್ಲ.", "ಆಯಿತು", "ಹಿಂದಕ್ಕೆ", "ಪ್ರೊಫೈಲ್", "ಮನೆ", "ಮನೆಗಳು",
            "ಫೋಟೋ ಸೇರಿಸಿ", "ಫೋಟೋ ಉಳಿಸಲಾಗುತ್ತಿದೆ", "ನೀವು", "ನೋಟ", "ಭಾಷೆ", "ಲಾಗ್ ಔಟ್",
            "ಉಳಿಸಲಾಗಲಿಲ್ಲ", "ಫೋಟೋ ಉಳಿಸಲಾಗಲಿಲ್ಲ", "ಸರಿ",
            "ಈಗ ಫೋಟೋ ಬೇಕು. ಈ ಫೋನಿನಲ್ಲಿ ಕ್ಯಾಮೆರಾ ಇಲ್ಲ.",
            "ಮತ್ತೆ ತೆಗೆಯಿರಿ", "ಕಳುಹಿಸಲು ಜರುಗಿಸಿ", "ಫೋಟೋ", "ಫೋಟೋ ತೆರೆಯಲಿಲ್ಲ.",
            "ಸಿಸ್ಟಮ್", "ಬೆಳಕು", "ಕತ್ತಲು",
            "ಡ್ಯಾಶ್‌ಬೋರ್ಡ್", "ಸಮುದಾಯ", "ಇನ್ನೂ ವಿನಂತಿಗಳಿಲ್ಲ.", "%@ ನಲ್ಲಿ ಇನ್ನೂ ವಿನಂತಿಗಳಿಲ್ಲ."
        ]),
        "ml": pack([
            "നിങ്ങളുടെ ഭാഷ തിരഞ്ഞെടുക്കുക", "നിർദ്ദേശം", "എല്ലാ ഭാഷകളും", "തിരയുക", "തുടരുക",
            "ഇനിയും ജോലിയില്ല.", "ഇനിയും വീടില്ല.", "കഴിഞ്ഞു", "പഴയപടി", "പ്രൊഫൈൽ", "വീട്", "വീടുകൾ",
            "ഫോട്ടോ ചേർക്കുക", "ഫോട്ടോ സേവ് ചെയ്യുന്നു", "നിങ്ങൾ", "രൂപം", "ഭാഷ", "ലോഗ് ഔട്ട്",
            "സേവ് ആയില്ല", "ഫോട്ടോ സേവ് ആയില്ല", "ശരി",
            "ഇപ്പോൾ ഫോട്ടോ വേണം. ഈ ഫോണിൽ ക്യാമറയില്ല.",
            "വീണ്ടും എടുക്കുക", "അയയ്ക്കാൻ വലിച്ചിടുക", "ഫോട്ടോ", "ഫോട്ടോ തുറന്നില്ല.",
            "സിസ്റ്റം", "വെളിച്ചം", "ഇരുട്ട്",
            "ഡാഷ്‌ബോർഡ്", "സമൂഹം", "ഇതുവരെ അഭ്യർത്ഥനകളില്ല.", "%@യിൽ ഇതുവരെ അഭ്യർത്ഥനകളില്ല."
        ]),
        "bn": pack([
            "আপনার ভাষা বেছে নিন", "প্রস্তাবিত", "সব ভাষা", "খুঁজুন", "চালিয়ে যান",
            "এখনও কোনো কাজ নেই।", "এখনও কোনো বাড়ি নেই।", "হয়েছে", "পূর্বাবস্থায়", "প্রোফাইল", "বাড়ি", "বাড়ি",
            "ছবি যোগ করুন", "ছবি সেভ হচ্ছে", "আপনি", "চেহারা", "ভাষা", "লগ আউট",
            "সেভ হয়নি", "ছবি সেভ হয়নি", "ঠিক আছে",
            "এখনই ছবি লাগবে, আর এই ফোনে ক্যামেরা নেই।",
            "আবার তুলুন", "পাঠাতে সরিয়ে দিন", "ছবি", "ছবি খোলা যায়নি।",
            "সিস্টেম", "আলো", "অন্ধকার",
            "ড্যাশবোর্ড", "সম্প্রদায়", "এখনও কোনো অনুরোধ নেই।", "%@-এ এখনও কোনো অনুরোধ নেই।"
        ]),
        "mr": pack([
            "तुमची भाषा निवडा", "सुचवलेल्या", "सर्व भाषा", "शोधा", "पुढे चला",
            "अजून काम नाही.", "अजून घर नाही.", "झाले", "पूर्ववत", "प्रोफाइल", "घर", "घरे",
            "फोटो जोडा", "फोटो सेव्ह होतो आहे", "तुम्ही", "रूप", "भाषा", "लॉग आउट",
            "सेव्ह झाले नाही", "फोटो सेव्ह झाला नाही", "ठीक आहे",
            "आत्ता फोटो हवा आहे, आणि या फोनमध्ये कॅमेरा नाही.",
            "पुन्हा घ्या", "पाठवण्यासाठी सरकवा", "फोटो", "फोटो उघडला नाही.",
            "सिस्टम", "उजेड", "गडद",
            "डॅशबोर्ड", "समुदाय", "अजून विनंत्या नाहीत.", "%@ मध्ये अजून विनंत्या नाहीत."
        ]),
        "gu": pack([
            "તમારી ભાષા પસંદ કરો", "સૂચવેલી", "બધી ભાષાઓ", "શોધો", "આગળ વધો",
            "હજી કોઈ કામ નથી.", "હજી કોઈ ઘર નથી.", "થઈ ગયું", "પાછું", "પ્રોફાઇલ", "ઘર", "ઘર",
            "ફોટો ઉમેરો", "ફોટો સાચવાય છે", "તમે", "દેખાવ", "ભાષા", "લૉગ આઉટ",
            "સાચવી શકાયું નહીં", "ફોટો સાચવી શકાયો નહીં", "બરાબર",
            "અત્યારે ફોટો જોઈએ, અને આ ફોનમાં કૅમેરા નથી.",
            "ફરી લો", "મોકલવા સરકાવો", "ફોટો", "ફોટો ખૂલ્યો નહીં.",
            "સિસ્ટમ", "અજવાળું", "અંધારું",
            "ડેશબોર્ડ", "સમુદાય", "હજી કોઈ વિનંતી નથી.", "%@માં હજી કોઈ વિનંતી નથી."
        ]),
        "pa": pack([
            "ਆਪਣੀ ਭਾਸ਼ਾ ਚੁਣੋ", "ਸੁਝਾਈਆਂ", "ਸਾਰੀਆਂ ਭਾਸ਼ਾਵਾਂ", "ਖੋਜੋ", "ਅੱਗੇ ਵਧੋ",
            "ਹਾਲੇ ਕੋਈ ਕੰਮ ਨਹੀਂ।", "ਹਾਲੇ ਕੋਈ ਘਰ ਨਹੀਂ।", "ਹੋ ਗਿਆ", "ਵਾਪਸ", "ਪ੍ਰੋਫ਼ਾਈਲ", "ਘਰ", "ਘਰ",
            "ਫੋਟੋ ਜੋੜੋ", "ਫੋਟੋ ਸੇਵ ਹੋ ਰਹੀ ਹੈ", "ਤੁਸੀਂ", "ਦਿੱਖ", "ਭਾਸ਼ਾ", "ਲੌਗ ਆਉਟ",
            "ਸੇਵ ਨਹੀਂ ਹੋ ਸਕੀ", "ਫੋਟੋ ਸੇਵ ਨਹੀਂ ਹੋ ਸਕੀ", "ਠੀਕ ਹੈ",
            "ਹੁਣੇ ਫੋਟੋ ਚਾਹੀਦੀ ਹੈ, ਇਸ ਫ਼ੋਨ ਵਿੱਚ ਕੈਮਰਾ ਨਹੀਂ।",
            "ਮੁੜ ਲਓ", "ਭੇਜਣ ਲਈ ਸਰਕਾਓ", "ਫੋਟੋ", "ਫੋਟੋ ਨਹੀਂ ਖੁਲ੍ਹੀ।",
            "ਸਿਸਟਮ", "ਰੌਸ਼ਨੀ", "ਹਨੇਰਾ",
            "ਡੈਸ਼ਬੋਰਡ", "ਭਾਈਚਾਰਾ", "ਹਾਲੇ ਕੋਈ ਬੇਨਤੀ ਨਹੀਂ।", "%@ ਵਿੱਚ ਹਾਲੇ ਕੋਈ ਬੇਨਤੀ ਨਹੀਂ।"
        ]),
        "ur": pack([
            "اپنی زبان منتخب کریں", "تجویز کردہ", "تمام زبانیں", "تلاش", "آگے بڑھیں",
            "ابھی کوئی کام نہیں۔", "ابھی کوئی گھر نہیں۔", "ہو گیا", "واپس", "پروفائل", "گھر", "گھر",
            "تصویر شامل کریں", "تصویر محفوظ ہو رہی ہے", "آپ", "ظہور", "زبان", "لاگ آؤٹ",
            "محفوظ نہیں ہو سکا", "تصویر محفوظ نہیں ہو سکی", "ٹھیک ہے",
            "ابھی تصویر چاہیے، اور اس فون میں کیمرہ نہیں۔",
            "دوبارہ لیں", "بھیجنے کے لیے سرکائیں", "تصویر", "تصویر نہیں کھل سکی۔",
            "سسٹم", "ہلکا", "گہرا",
            "ڈیش بورڈ", "کمیونٹی", "ابھی کوئی درخواست نہیں۔", "%@ میں ابھی کوئی درخواست نہیں۔"
        ]),
        "or": pack([
            "ଆପଣଙ୍କ ଭାଷା ବାଛନ୍ତୁ", "ପରାମର୍ଶିତ", "ସମସ୍ତ ଭାଷା", "ଖୋଜନ୍ତୁ", "ଆଗକୁ ବଢ଼ନ୍ତୁ",
            "ଏଯାଏଁ କୌଣସି କାମ ନାହିଁ।", "ଏଯାଏଁ କୌଣସି ଘର ନାହିଁ।", "ହୋଇଗଲା", "ପୂର୍ବବତ୍", "ପ୍ରୋଫାଇଲ୍", "ଘର", "ଘର",
            "ଫଟୋ ଯୋଡନ୍ତୁ", "ଫଟୋ ସେଭ୍ ହେଉଛି", "ଆପଣ", "ଦେଖା", "ଭାଷା", "ଲଗ୍ ଆଉଟ୍",
            "ସେଭ୍ ହେଲା ନାହିଁ", "ଫଟୋ ସେଭ୍ ହେଲା ନାହିଁ", "ଠିକ୍ ଅଛି",
            "ଏଠି ଫଟୋ ଦରକାର, ଏବଂ ଏହି ଫୋନରେ କ୍ୟାମେରା ନାହିଁ।",
            "ଆଉଥରେ ନିଅନ୍ତୁ", "ପଠାଇବାକୁ ସର୍ସାନ୍ତୁ", "ଫଟୋ", "ଫଟୋ ଖୋଲିଲା ନାହିଁ।",
            "ସିଷ୍ଟମ୍", "ଆଲୋକ", "ଅନ୍ଧାର",
            "ଡ୍ୟାସବୋର୍ଡ", "ସମୁଦାୟ", "ଏପର୍ଯ୍ୟନ୍ତ କୌଣସି ଅନୁରୋଧ ନାହିଁ।", "%@ରେ ଏପର୍ଯ୍ୟନ୍ତ କୌଣସି ଅନୁରୋଧ ନାହିଁ।"
        ]),
        "as": pack([
            "আপোনাৰ ভাষা বাছনি কৰক", "পৰামৰ্শিত", "সকলো ভাষা", "বিচাৰক", "আগবাঢ়ক",
            "এতিয়াও কোনো কাম নাই।", "এতিয়াও কোনো ঘৰ নাই।", "হ’ল", "আগৰ দৰে", "প্ৰ’ফাইল", "ঘৰ", "ঘৰ",
            "ফটো যোগ কৰক", "ফটো ছেভ হৈ আছে", "আপুনি", "ৰূপ", "ভাষা", "লগ আউট",
            "ছেভ নহ’ল", "ফটো ছেভ নহ’ল", "ঠিক আছে",
            "এতিয়াই ফটো লাগে, এই ফোনত কেমেৰা নাই।",
            "আকৌ তুলক", "পঠিয়াবলৈ সৰাওক", "ফটো", "ফটো নুখুলিলে।",
            "ছিষ্টেম", "পোহৰ", "আন্ধাৰ",
            "ডেশব’ৰ্ড", "সম্প্ৰদায়", "এতিয়াও কোনো অনুৰোধ নাই।", "%@ত এতিয়াও কোনো অনুৰোধ নাই।"
        ]),
        "ne": pack([
            "आफ्नो भाषा छान्नुहोस्", "सुझाइएको", "सबै भाषा", "खोज्नुहोस्", "अगाडि बढ्नुहोस्",
            "अहिले कुनै काम छैन।", "अहिले कुनै घर छैन।", "भयो", "पहिले जस्तै", "प्रोफाइल", "घर", "घरहरू",
            "फोटो थप्नुहोस्", "फोटो सेभ हुँदै छ", "तपाईं", "रूप", "भाषा", "लग आउट",
            "सेभ भएन", "फोटो सेभ भएन", "ठीक छ",
            "अहिले फोटो चाहिन्छ, र यो फोनमा क्यामेरा छैन।",
            "फेरि लिनुहोस्", "पठाउन सार्नुहोस्", "फोटो", "फोटो खुलेन।",
            "सिस्टम", "उज्यालो", "अँध्यारो",
            "ड्यासबोर्ड", "समुदाय", "अहिलेसम्म कुनै अनुरोध छैन।", "%@ मा अहिलेसम्म कुनै अनुरोध छैन।"
        ]),
        "es": pack([
            "Elige tu idioma", "Sugeridos", "Todos los idiomas", "Buscar", "Continuar",
            "Aún no hay tareas.", "Aún no hay casa.", "Hecho", "Deshacer", "Perfil", "Casa", "Casas",
            "Añadir foto", "Guardando foto", "Tú", "Apariencia", "Idioma", "Cerrar sesión",
            "No se pudo guardar", "No se pudo guardar la foto", "OK",
            "Hace falta una foto ahora, y este teléfono no tiene cámara.",
            "Repetir", "Desliza para enviar", "Foto", "No se pudo abrir la foto.",
            "Sistema", "Claro", "Oscuro",
            "Tablero", "Comunidad", "Aún no hay solicitudes.", "Aún no hay solicitudes en %@."
        ]),
        "fr": pack([
            "Choisissez votre langue", "Suggérées", "Toutes les langues", "Rechercher", "Continuer",
            "Pas encore de tâches.", "Pas encore de maison.", "Fait", "Annuler", "Profil", "Maison", "Maisons",
            "Ajouter une photo", "Enregistrement de la photo", "Vous", "Apparence", "Langue", "Se déconnecter",
            "Enregistrement impossible", "La photo n’a pas pu être enregistrée", "OK",
            "Une photo est nécessaire maintenant, et ce téléphone n’a pas d’appareil photo.",
            "Reprendre", "Glisser pour envoyer", "Photo", "La photo n’a pas pu être ouverte.",
            "Système", "Clair", "Sombre",
            "Tableau de bord", "Communauté", "Pas encore de demandes.", "Pas encore de demandes à %@."
        ]),
        "ar": pack([
            "اختر لغتك", "مقترحة", "كل اللغات", "بحث", "متابعة",
            "لا مهام بعد.", "لا منزل بعد.", "تم", "تراجع", "الملف", "المنزل", "المنازل",
            "أضف صورة", "جارٍ حفظ الصورة", "أنت", "المظهر", "اللغة", "تسجيل الخروج",
            "تعذر الحفظ", "تعذر حفظ الصورة", "حسنًا",
            "نحتاج صورة الآن، وهذا الهاتف بلا كاميرا.",
            "أعد التصوير", "اسحب للإرسال", "صورة", "تعذر فتح الصورة.",
            "النظام", "فاتح", "داكن",
            "لوحة المعلومات", "المجتمع", "لا طلبات بعد.", "لا طلبات في %@ بعد."
        ]),
        "pt": pack([
            "Escolha seu idioma", "Sugeridos", "Todos os idiomas", "Buscar", "Continuar",
            "Ainda não há tarefas.", "Ainda não há casa.", "Feito", "Desfazer", "Perfil", "Casa", "Casas",
            "Adicionar foto", "Salvando foto", "Você", "Aparência", "Idioma", "Sair",
            "Não foi possível salvar", "Não foi possível salvar a foto", "OK",
            "É preciso uma foto agora, e este telefone não tem câmera.",
            "Tirar de novo", "Deslize para enviar", "Foto", "Não foi possível abrir a foto.",
            "Sistema", "Claro", "Escuro",
            "Painel", "Comunidade", "Ainda não há pedidos.", "Ainda não há pedidos em %@."
        ]),
        "de": pack([
            "Wähle deine Sprache", "Vorschläge", "Alle Sprachen", "Suchen", "Weiter",
            "Noch keine Aufgaben.", "Noch kein Zuhause.", "Fertig", "Rückgängig", "Profil", "Zuhause", "Häuser",
            "Foto hinzufügen", "Foto wird gespeichert", "Du", "Darstellung", "Sprache", "Abmelden",
            "Speichern fehlgeschlagen", "Das Foto konnte nicht gespeichert werden", "OK",
            "Ein Foto ist jetzt nötig, und dieses Telefon hat keine Kamera.",
            "Neu aufnehmen", "Zum Senden schieben", "Foto", "Das Foto konnte nicht geöffnet werden.",
            "System", "Hell", "Dunkel",
            "Übersicht", "Gemeinschaft", "Noch keine Anfragen.", "Noch keine Anfragen in %@."
        ]),
        "it": pack([
            "Scegli la tua lingua", "Consigliate", "Tutte le lingue", "Cerca", "Continua",
            "Nessun lavoro ancora.", "Nessuna casa ancora.", "Fatto", "Annulla", "Profilo", "Casa", "Case",
            "Aggiungi foto", "Salvataggio foto", "Tu", "Aspetto", "Lingua", "Esci",
            "Salvataggio non riuscito", "La foto non è stata salvata", "OK",
            "Serve una foto adesso, e questo telefono non ha la fotocamera.",
            "Rifai", "Scorri per inviare", "Foto", "Impossibile aprire la foto.",
            "Sistema", "Chiaro", "Scuro",
            "Pannello", "Comunità", "Nessuna richiesta ancora.", "Nessuna richiesta a %@ ancora."
        ]),
        "ru": pack([
            "Выберите язык", "Рекомендуемые", "Все языки", "Поиск", "Дальше",
            "Пока нет дел.", "Пока нет дома.", "Готово", "Отменить", "Профиль", "Дом", "Дома",
            "Добавить фото", "Сохранение фото", "Вы", "Оформление", "Язык", "Выйти",
            "Не удалось сохранить", "Не удалось сохранить фото", "Хорошо",
            "Нужно фото сейчас, а в этом телефоне нет камеры.",
            "Переснять", "Проведите, чтобы отправить", "Фото", "Не удалось открыть фото.",
            "Система", "Светлая", "Тёмная",
            "Панель", "Сообщество", "Запросов пока нет.", "В %@ запросов пока нет."
        ]),
        "zh-Hans": pack([
            "选择你的语言", "推荐", "所有语言", "搜索", "继续",
            "还没有任务。", "还没有家。", "完成", "撤销", "个人资料", "家", "住家",
            "添加照片", "正在保存照片", "你", "外观", "语言", "退出登录",
            "无法保存", "无法保存照片", "好",
            "需要当场拍照，但这台手机没有相机。",
            "重拍", "滑动提交", "照片", "无法打开照片。",
            "系统", "浅色", "深色",
            "看板", "社区", "还没有请求。", "%@还没有请求。"
        ]),
        "zh-Hant": pack([
            "選擇你的語言", "建議", "所有語言", "搜尋", "繼續",
            "還沒有工作。", "還沒有家。", "完成", "復原", "個人資料", "家", "住家",
            "加入照片", "正在儲存照片", "你", "外觀", "語言", "登出",
            "無法儲存", "無法儲存照片", "好",
            "需要當場拍照，但這支手機沒有相機。",
            "重拍", "滑動送出", "照片", "無法開啟照片。",
            "系統", "淺色", "深色",
            "看板", "社群", "還沒有請求。", "%@還沒有請求。"
        ]),
        "ja": pack([
            "言語を選んでください", "おすすめ", "すべての言語", "検索", "続ける",
            "まだ仕事がありません。", "まだ家がありません。", "完了", "元に戻す", "プロフィール", "家", "家",
            "写真を追加", "写真を保存しています", "あなた", "外観", "言語", "ログアウト",
            "保存できませんでした", "写真を保存できませんでした", "OK",
            "今の写真が必要ですが、この電話にカメラがありません。",
            "撮り直す", "送るにはスライド", "写真", "写真を開けませんでした。",
            "システム", "ライト", "ダーク",
            "ダッシュボード", "コミュニティ", "依頼はまだありません。", "%@にはまだ依頼がありません。"
        ]),
        "ko": pack([
            "언어를 고르세요", "추천", "모든 언어", "검색", "계속",
            "아직 일이 없습니다.", "아직 집이 없습니다.", "완료", "실행 취소", "프로필", "집", "집",
            "사진 추가", "사진을 저장하는 중", "나", "모양", "언어", "로그아웃",
            "저장하지 못했습니다", "사진을 저장하지 못했습니다", "확인",
            "지금 사진이 필요한데, 이 전화에는 카메라가 없습니다.",
            "다시 찍기", "보내려면 밀기", "사진", "사진을 열지 못했습니다.",
            "시스템", "라이트", "다크",
            "대시보드", "커뮤니티", "아직 요청이 없습니다.", "%@에는 아직 요청이 없습니다."
        ]),
        "id": pack([
            "Pilih bahasa Anda", "Disarankan", "Semua bahasa", "Cari", "Lanjut",
            "Belum ada tugas.", "Belum ada rumah.", "Selesai", "Urungkan", "Profil", "Rumah", "Rumah",
            "Tambah foto", "Menyimpan foto", "Anda", "Tampilan", "Bahasa", "Keluar",
            "Tidak bisa disimpan", "Foto tidak bisa disimpan", "OK",
            "Foto saat ini diperlukan, dan ponsel ini tidak punya kamera.",
            "Ambil ulang", "Geser untuk kirim", "Foto", "Foto tidak bisa dibuka.",
            "Sistem", "Terang", "Gelap",
            "Dasbor", "Komunitas", "Belum ada permintaan.", "Belum ada permintaan di %@."
        ]),
        "ms": pack([
            "Pilih bahasa anda", "Dicadangkan", "Semua bahasa", "Cari", "Teruskan",
            "Belum ada tugas.", "Belum ada rumah.", "Selesai", "Buat asal", "Profil", "Rumah", "Rumah",
            "Tambah foto", "Menyimpan foto", "Anda", "Penampilan", "Bahasa", "Log keluar",
            "Tidak dapat disimpan", "Foto tidak dapat disimpan", "OK",
            "Foto semasa diperlukan, dan telefon ini tiada kamera.",
            "Ambil semula", "Luncur untuk hantar", "Foto", "Foto tidak dapat dibuka.",
            "Sistem", "Cerah", "Gelap",
            "Papan pemuka", "Komuniti", "Belum ada permintaan.", "Belum ada permintaan di %@."
        ]),
        "tr": pack([
            "Dilinizi seçin", "Önerilen", "Tüm diller", "Ara", "Devam",
            "Henüz iş yok.", "Henüz ev yok.", "Bitti", "Geri al", "Profil", "Ev", "Evler",
            "Fotoğraf ekle", "Fotoğraf kaydediliyor", "Siz", "Görünüm", "Dil", "Çıkış",
            "Kaydedilemedi", "Fotoğraf kaydedilemedi", "Tamam",
            "Şimdi bir fotoğraf gerekli, ve bu telefonda kamera yok.",
            "Yeniden çek", "Göndermek için kaydır", "Fotoğraf", "Fotoğraf açılamadı.",
            "Sistem", "Açık", "Koyu",
            "Panel", "Topluluk", "Henüz istek yok.", "%@ içinde henüz istek yok."
        ]),
        "vi": pack([
            "Chọn ngôn ngữ của bạn", "Gợi ý", "Tất cả ngôn ngữ", "Tìm", "Tiếp tục",
            "Chưa có việc.", "Chưa có nhà.", "Xong", "Hoàn tác", "Hồ sơ", "Nhà", "Các nhà",
            "Thêm ảnh", "Đang lưu ảnh", "Bạn", "Giao diện", "Ngôn ngữ", "Đăng xuất",
            "Không lưu được", "Không lưu được ảnh", "OK",
            "Cần ảnh ngay lúc này, và điện thoại này không có máy ảnh.",
            "Chụp lại", "Trượt để gửi", "Ảnh", "Không mở được ảnh.",
            "Hệ thống", "Sáng", "Tối",
            "Bảng điều khiển", "Cộng đồng", "Chưa có yêu cầu.", "Chưa có yêu cầu ở %@."
        ]),
        "th": pack([
            "เลือกภาษาของคุณ", "แนะนำ", "ทุกภาษา", "ค้นหา", "ต่อไป",
            "ยังไม่มีงาน", "ยังไม่มีบ้าน", "เสร็จ", "เลิกทำ", "โปรไฟล์", "บ้าน", "บ้าน",
            "เพิ่มรูป", "กำลังบันทึกรูป", "คุณ", "รูปลักษณ์", "ภาษา", "ออกจากระบบ",
            "บันทึกไม่ได้", "บันทึกรูปไม่ได้", "ตกลง",
            "ต้องถ่ายรูปตอนนี้ แต่โทรศัพท์นี้ไม่มีกล้อง",
            "ถ่ายใหม่", "เลื่อนเพื่อส่ง", "รูป", "เปิดรูปไม่ได้",
            "ระบบ", "สว่าง", "มืด",
            "แดชบอร์ด", "ชุมชน", "ยังไม่มีคำขอ", "ยังไม่มีคำขอใน %@"
        ]),
        "pl": pack([
            "Wybierz język", "Sugerowane", "Wszystkie języki", "Szukaj", "Dalej",
            "Nie ma jeszcze zadań.", "Nie ma jeszcze domu.", "Gotowe", "Cofnij", "Profil", "Dom", "Domy",
            "Dodaj zdjęcie", "Zapisywanie zdjęcia", "Ty", "Wygląd", "Język", "Wyloguj",
            "Nie udało się zapisać", "Nie udało się zapisać zdjęcia", "OK",
            "Potrzebne jest zdjęcie teraz, a ten telefon nie ma aparatu.",
            "Ponów", "Przesuń, aby wysłać", "Zdjęcie", "Nie udało się otworzyć zdjęcia.",
            "System", "Jasny", "Ciemny",
            "Panel", "Społeczność", "Nie ma jeszcze próśb.", "Nie ma jeszcze próśb w %@."
        ]),
        "nl": pack([
            "Kies je taal", "Voorgesteld", "Alle talen", "Zoeken", "Verder",
            "Nog geen taken.", "Nog geen huis.", "Klaar", "Ongedaan", "Profiel", "Huis", "Huizen",
            "Foto toevoegen", "Foto opslaan", "Jij", "Weergave", "Taal", "Uitloggen",
            "Opslaan lukte niet", "De foto is niet opgeslagen", "OK",
            "Er is nu een foto nodig, en deze telefoon heeft geen camera.",
            "Opnieuw", "Schuif om te versturen", "Foto", "De foto kon niet worden geopend.",
            "Systeem", "Licht", "Donker",
            "Overzicht", "Gemeenschap", "Nog geen verzoeken.", "Nog geen verzoeken in %@."
        ]),
        "uk": pack([
            "Оберіть мову", "Пропоновані", "Усі мови", "Пошук", "Далі",
            "Ще немає справ.", "Ще немає дому.", "Готово", "Скасувати", "Профіль", "Дім", "Доми",
            "Додати фото", "Збереження фото", "Ви", "Вигляд", "Мова", "Вийти",
            "Не вдалося зберегти", "Не вдалося зберегти фото", "Гаразд",
            "Потрібне фото зараз, а в цьому телефоні немає камери.",
            "Перефотографувати", "Проведіть, щоб надіслати", "Фото", "Не вдалося відкрити фото.",
            "Система", "Світла", "Темна",
            "Панель", "Спільнота", "Запитів ще немає.", "У %@ запитів ще немає."
        ]),
        "fa": pack([
            "زبان خود را انتخاب کنید", "پیشنهادی", "همه زبان‌ها", "جستجو", "ادامه",
            "هنوز کاری نیست.", "هنوز خانه‌ای نیست.", "انجام شد", "برگرداندن", "نمایه", "خانه", "خانه‌ها",
            "افزودن عکس", "در حال ذخیره عکس", "شما", "ظاهر", "زبان", "خروج",
            "ذخیره نشد", "عکس ذخیره نشد", "باشه",
            "الان عکس لازم است و این گوشی دوربین ندارد.",
            "دوباره", "برای فرستادن بکشید", "عکس", "عکس باز نشد.",
            "سیستم", "روشن", "تاریک",
            "داشبورد", "جامعه", "هنوز درخواستی نیست.", "در %@ هنوز درخواستی نیست."
        ]),
        "sw": pack([
            "Chagua lugha yako", "Zinazopendekezwa", "Lugha zote", "Tafuta", "Endelea",
            "Bado hakuna kazi.", "Bado hakuna nyumba.", "Imekamilika", "Tendua", "Wasifu", "Nyumba", "Nyumba",
            "Ongeza picha", "Inahifadhi picha", "Wewe", "Mwonekano", "Lugha", "Toka",
            "Haikuhifadhiwa", "Picha haikuhifadhiwa", "Sawa",
            "Picha ya sasa inahitajika, na simu hii haina kamera.",
            "Piga tena", "Telezesha kutuma", "Picha", "Picha haikufunguka.",
            "Mfumo", "Mwanga", "Giza",
            "Dashibodi", "Jumuiya", "Bado hakuna maombi.", "Bado hakuna maombi katika %@."
        ]),
        "fil": pack([
            "Piliin ang wika mo", "Iminumungkahi", "Lahat ng wika", "Hanapin", "Magpatuloy",
            "Wala pang gawain.", "Wala pang bahay.", "Tapos", "Ibalik", "Profile", "Bahay", "Mga bahay",
            "Magdagdag ng larawan", "Sine-save ang larawan", "Ikaw", "Hitsura", "Wika", "Mag-log out",
            "Hindi na-save", "Hindi na-save ang larawan", "OK",
            "Kailangan ng larawan ngayon, at walang camera ang teleponong ito.",
            "Ulitin", "I-slide para ipadala", "Larawan", "Hindi mabuksan ang larawan.",
            "System", "Maliwanag", "Madilim",
            "Dashboard", "Komunidad", "Wala pang kahilingan.", "Wala pang kahilingan sa %@."
        ]),
        "si": pack([
            "ඔබේ භාෂාව තෝරන්න", "යෝජිත", "සියලු භාෂා", "සොයන්න", "ඉදිරියට",
            "තවම කාර්ය නැත.", "තවම නිවසක් නැත.", "ඉවරයි", "අහෝසි කරන්න", "පැතිකඩ", "නිවස", "නිවාස",
            "ඡායාරූපය එකතු කරන්න", "ඡායාරූපය සුරකිමින්", "ඔබ", "පෙනුම", "භාෂාව", "ඉවත් වන්න",
            "සුරැකිය නොහැකි විය", "ඡායාරූපය සුරැකිය නොහැකි විය", "හරි",
            "ඡායාරූපයක් අවශ්‍යයි. මෙම දුරකථනයේ කැමරාවක් නැත.",
            "නැවත ගන්න", "යැවීමට ලිස්සවන්න", "ඡායාරූපය", "ඡායාරූපය විවෘත කළ නොහැකි විය.",
            "පද්ධතිය", "එළිය", "අඳුර",
            "උපකරණ පුවරුව", "ප්‍රජාව", "තවම ඉල්ලීම් නැත.", "%@ හි තවම ඉල්ලීම් නැත."
        ])
    ]

    private static func pack(_ values: [String]) -> [String: String] {
        precondition(values.count == WorkerPhrase.allCases.count)
        return Dictionary(uniqueKeysWithValues: zip(WorkerPhrase.allCases, values).map { ($0.rawValue, $1) })
    }
}

/// On-device translations of the household's own words, keyed by the original line.
@MainActor
@Observable
final class WorkerSpeech {
    var text: [String: String] = [:]
    private var language = ""

    func reset(to language: String) {
        guard self.language != language else { return }
        self.language = language
        text = [:]
    }

    func show(_ source: String, language: String) -> String {
        let key = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, WorkerLanguage.canonical(language) != "en" else { return source }
        let local = WorkerLines.line(key, language)
        if local.compare(key, options: .caseInsensitive) != .orderedSame { return local }
        if let done = text[key], done.compare(key, options: .caseInsensitive) != .orderedSame {
            return done
        }
        return local
    }

    func keep(_ pairs: [(String, String)]) {
        var next = text
        for (source, target) in pairs {
            let key = source.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty else { continue }
            let line = target.trimmingCharacters(in: .whitespacesAndNewlines)
            next[key] = line.isEmpty ? key : line
        }
        text = next
    }
}

/// Reads one task aloud in the worker's current language. The speaking id is empty when nothing is playing.
@MainActor
@Observable
final class WorkerReader: NSObject, AVSpeechSynthesizerDelegate {
    private(set) var speakingID = ""
    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    func toggle(_ id: String, text: String, language: String) {
        if speakingID == id {
            halt()
            return
        }
        let line = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: line)
        utterance.voice = Self.voice(for: language)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        speakingID = id
        prepareAudio()
        synth.speak(utterance)
    }

    func halt() {
        synth.stopSpeaking(at: .immediate)
        speakingID = ""
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if !synth.isSpeaking { speakingID = "" }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            if !synth.isSpeaking { speakingID = "" }
        }
    }

    private func prepareAudio() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    private static func voice(for language: String) -> AVSpeechSynthesisVoice? {
        let code = WorkerLanguage.canonical(language)
        let preferred = regions[code] ?? code
        let voices = AVSpeechSynthesisVoice.speechVoices()
        if let match = voices.first(where: { $0.language.caseInsensitiveCompare(preferred) == .orderedSame }) {
            return match
        }
        let prefix = preferred.split(separator: "-").first.map(String.init) ?? code
        if let match = voices.first(where: { $0.language.lowercased().hasPrefix(prefix.lowercased() + "-") || $0.language.lowercased() == prefix.lowercased() }) {
            return match
        }
        return AVSpeechSynthesisVoice(language: preferred)
    }

    private static let regions: [String: String] = [
        "en": "en-IN", "hi": "hi-IN", "ta": "ta-IN", "te": "te-IN", "kn": "kn-IN",
        "ml": "ml-IN", "bn": "bn-IN", "mr": "mr-IN", "gu": "gu-IN", "pa": "pa-IN",
        "ur": "ur-IN", "or": "or-IN", "as": "as-IN", "ne": "ne-NP",
        "es": "es-ES", "fr": "fr-FR", "ar": "ar-SA", "pt": "pt-BR", "de": "de-DE",
        "it": "it-IT", "ru": "ru-RU", "zh-Hans": "zh-CN", "zh-Hant": "zh-TW",
        "ja": "ja-JP", "ko": "ko-KR", "id": "id-ID", "ms": "ms-MY", "tr": "tr-TR",
        "vi": "vi-VN", "th": "th-TH", "pl": "pl-PL", "nl": "nl-NL", "uk": "uk-UA",
        "fa": "fa-IR", "sw": "sw-KE", "fil": "fil-PH", "si": "si-LK"
    ]
}

struct WorkerLanguage: Identifiable, Hashable {
    var code: String
    var native: String
    var english: String
    var id: String { code }

    static let storageKey = "workerLanguage"

    static let all: [WorkerLanguage] = catalog.sorted {
        $0.english.localizedStandardCompare($1.english) == .orderedAscending
    }

    static func find(_ code: String) -> WorkerLanguage? {
        let key = canonical(code)
        return all.first { $0.code == key }
    }

    static func nativeName(_ code: String) -> String {
        find(code)?.native ?? code
    }

    static func isRTL(_ code: String) -> Bool {
        ["ar", "ur", "fa"].contains(canonical(code))
    }

    static func canonical(_ code: String) -> String {
        if catalog.contains(where: { $0.code == code }) { return code }
        let lower = code.lowercased().replacingOccurrences(of: "_", with: "-")
        if lower.contains("hant") || lower.hasPrefix("zh-tw") || lower.hasPrefix("zh-hk") || lower.hasPrefix("zh-mo") {
            return "zh-Hant"
        }
        if lower.hasPrefix("zh") { return "zh-Hans" }
        let base = lower.split(separator: "-").first.map(String.init) ?? lower
        let aliases = ["tl": "fil", "in": "id"]
        let mapped = aliases[base] ?? base
        return catalog.first { $0.code.lowercased() == mapped }?.code ?? "en"
    }

    private static let catalog: [WorkerLanguage] = [
        .init(code: "en", native: "English", english: "English"),
        .init(code: "hi", native: "हिन्दी", english: "Hindi"),
        .init(code: "ta", native: "தமிழ்", english: "Tamil"),
        .init(code: "te", native: "తెలుగు", english: "Telugu"),
        .init(code: "kn", native: "ಕನ್ನಡ", english: "Kannada"),
        .init(code: "ml", native: "മലയാളം", english: "Malayalam"),
        .init(code: "bn", native: "বাংলা", english: "Bengali"),
        .init(code: "mr", native: "मराठी", english: "Marathi"),
        .init(code: "gu", native: "ગુજરાતી", english: "Gujarati"),
        .init(code: "pa", native: "ਪੰਜਾਬੀ", english: "Punjabi"),
        .init(code: "ur", native: "اردو", english: "Urdu"),
        .init(code: "or", native: "ଓଡ଼ିଆ", english: "Odia"),
        .init(code: "as", native: "অসমীয়া", english: "Assamese"),
        .init(code: "ne", native: "नेपाली", english: "Nepali"),
        .init(code: "es", native: "Español", english: "Spanish"),
        .init(code: "fr", native: "Français", english: "French"),
        .init(code: "ar", native: "العربية", english: "Arabic"),
        .init(code: "pt", native: "Português", english: "Portuguese"),
        .init(code: "de", native: "Deutsch", english: "German"),
        .init(code: "it", native: "Italiano", english: "Italian"),
        .init(code: "ru", native: "Русский", english: "Russian"),
        .init(code: "zh-Hans", native: "简体中文", english: "Chinese Simplified"),
        .init(code: "zh-Hant", native: "繁體中文", english: "Chinese Traditional"),
        .init(code: "ja", native: "日本語", english: "Japanese"),
        .init(code: "ko", native: "한국어", english: "Korean"),
        .init(code: "id", native: "Bahasa Indonesia", english: "Indonesian"),
        .init(code: "ms", native: "Bahasa Melayu", english: "Malay"),
        .init(code: "tr", native: "Türkçe", english: "Turkish"),
        .init(code: "vi", native: "Tiếng Việt", english: "Vietnamese"),
        .init(code: "th", native: "ไทย", english: "Thai"),
        .init(code: "pl", native: "Polski", english: "Polish"),
        .init(code: "nl", native: "Nederlands", english: "Dutch"),
        .init(code: "uk", native: "Українська", english: "Ukrainian"),
        .init(code: "fa", native: "فارسی", english: "Persian"),
        .init(code: "sw", native: "Kiswahili", english: "Swahili"),
        .init(code: "fil", native: "Filipino", english: "Filipino"),
        .init(code: "si", native: "සිංහල", english: "Sinhala")
    ]
}

enum WorkerLanguageSuggestions {
    /// Languages spoken where the phone is, before GPS returns. The clock's time zone is the location; the region setting is only a backup.
    static func immediate() -> [String] {
        let country = country(from: TimeZone.current.identifier) ?? Locale.current.region?.identifier
        guard let country, !country.isEmpty else { return ["en"] }
        return languages(country: country, area: nil)
    }

    static func load() async -> [String] {
        let fallback = immediate()
        guard let place = await WorkerLocator().place() else { return fallback }
        let codes = languages(country: place.country, area: place.area)
        return codes.isEmpty ? fallback : codes
    }

    private static func languages(country: String, area: String?) -> [String] {
        let country = country.uppercased()
        if country == "IN" {
            if let area, let local = indiaLanguages(in: area) { return local }
            return ["hi", "en", "ta", "te", "kn", "ml", "bn", "mr", "gu", "pa", "ur"]
        }
        let codes = countries[country] ?? ["en"]
        return codes.filter { WorkerLanguage.find($0) != nil }
    }

    /// Longest matching place name wins, so Bengaluru is Kannada and Uttarakhand is not read as Uttar Pradesh.
    private static func indiaLanguages(in area: String) -> [String]? {
        let folded = area.lowercased()
        var best: (length: Int, codes: [String])?
        for (hint, codes) in indiaHints where folded.contains(hint) {
            if best == nil || hint.count > best!.length {
                best = (hint.count, codes)
            }
        }
        if let best { return best.codes }
        let tokens = Set(folded.split { !$0.isLetter }.map(String.init))
        for (token, codes) in indiaCodes where tokens.contains(token) {
            return codes
        }
        return nil
    }

    private static let indiaHints: [(String, [String])] = [
        ("thiruvananthapuram", ["ml", "en"]),
        ("tiruchirappalli", ["ta", "en"]),
        ("visakhapatnam", ["te", "en"]),
        ("secunderabad", ["te", "ur", "hi", "en"]),
        ("puducherry", ["ta", "en"]),
        ("pondicherry", ["ta", "en"]),
        ("uttarakhand", ["hi", "en"]),
        ("uttar pradesh", ["hi", "en"]),
        ("madhya pradesh", ["hi", "en"]),
        ("west bengal", ["bn", "hi", "en"]),
        ("andhra pradesh", ["te", "en"]),
        ("himachal", ["hi", "en"]),
        ("chhattisgarh", ["hi", "en"]),
        ("chandigarh", ["hi", "pa", "en"]),
        ("bengaluru", ["kn", "en"]),
        ("bangalore", ["kn", "en"]),
        ("hyderabad", ["te", "ur", "hi", "en"]),
        ("vijayawada", ["te", "en"]),
        ("coimbatore", ["ta", "en"]),
        ("tirunelveli", ["ta", "en"]),
        ("thiruvananthapuram", ["ml", "en"]),
        ("trivandrum", ["ml", "en"]),
        ("kozhikode", ["ml", "en"]),
        ("mangaluru", ["kn", "en"]),
        ("mangalore", ["kn", "en"]),
        ("bhubaneswar", ["or", "hi", "en"]),
        ("ahmedabad", ["gu", "hi", "en"]),
        ("vadodara", ["gu", "hi", "en"]),
        ("jalandhar", ["pa", "hi", "en"]),
        ("ludhiana", ["pa", "hi", "en"]),
        ("amritsar", ["pa", "hi", "en"]),
        ("ghaziabad", ["hi", "en"]),
        ("gurugram", ["hi", "pa", "en"]),
        ("gurgaon", ["hi", "pa", "en"]),
        ("faridabad", ["hi", "pa", "en"]),
        ("guwahati", ["as", "hi", "en"]),
        ("srinagar", ["ur", "hi", "en"]),
        ("kolkata", ["bn", "hi", "en"]),
        ("calcutta", ["bn", "hi", "en"]),
        ("chennai", ["ta", "en"]),
        ("madurai", ["ta", "en"]),
        ("mysuru", ["kn", "en"]),
        ("mysore", ["kn", "en"]),
        ("mumbai", ["mr", "hi", "en"]),
        ("bombay", ["mr", "hi", "en"]),
        ("nagpur", ["mr", "hi", "en"]),
        ("nashik", ["mr", "hi", "en"]),
        ("lucknow", ["hi", "en"]),
        ("varanasi", ["hi", "en"]),
        ("indore", ["hi", "en"]),
        ("bhopal", ["hi", "en"]),
        ("jaipur", ["hi", "en"]),
        ("kanpur", ["hi", "en"]),
        ("patna", ["hi", "en"]),
        ("surat", ["gu", "hi", "en"]),
        ("rajkot", ["gu", "hi", "en"]),
        ("baroda", ["gu", "hi", "en"]),
        ("kochi", ["ml", "en"]),
        ("calicut", ["ml", "en"]),
        ("thrissur", ["ml", "en"]),
        ("ernakulam", ["ml", "en"]),
        ("howrah", ["bn", "hi", "en"]),
        ("cuttack", ["or", "hi", "en"]),
        ("rourkela", ["or", "hi", "en"]),
        ("gangtok", ["ne", "hi", "en"]),
        ("panaji", ["hi", "en"]),
        ("margao", ["hi", "en"]),
        ("vellore", ["ta", "en"]),
        ("trichy", ["ta", "en"]),
        ("vizag", ["te", "en"]),
        ("guntur", ["te", "en"]),
        ("tirupati", ["te", "en"]),
        ("nellore", ["te", "en"]),
        ("warangal", ["te", "hi", "en"]),
        ("hubballi", ["kn", "en"]),
        ("hubli", ["kn", "en"]),
        ("thane", ["mr", "hi", "en"]),
        ("pune", ["mr", "hi", "en"]),
        ("noida", ["hi", "en"]),
        ("agra", ["hi", "en"]),
        ("tamil nadu", ["ta", "en"]),
        ("tamilnadu", ["ta", "en"]),
        ("karnataka", ["kn", "en"]),
        ("telangana", ["te", "ur", "hi", "en"]),
        ("kerala", ["ml", "en"]),
        ("maharashtra", ["mr", "hi", "en"]),
        ("gujarat", ["gu", "hi", "en"]),
        ("rajasthan", ["hi", "en"]),
        ("jharkhand", ["hi", "en"]),
        ("chhattisgarh", ["hi", "en"]),
        ("uttarakhand", ["hi", "en"]),
        ("arunachal", ["hi", "en"]),
        ("meghalaya", ["en", "hi"]),
        ("nagaland", ["en", "hi"]),
        ("himachal", ["hi", "en"]),
        ("chandigarh", ["hi", "pa", "en"]),
        ("puducherry", ["ta", "en"]),
        ("lakshadweep", ["ml", "en"]),
        ("andaman", ["hi", "en"]),
        ("kashmir", ["ur", "hi", "en"]),
        ("ladakh", ["hi", "ur", "en"]),
        ("mizoram", ["en", "hi"]),
        ("manipur", ["hi", "en"]),
        ("tripura", ["bn", "hi", "en"]),
        ("sikkim", ["ne", "hi", "en"]),
        ("haryana", ["hi", "pa", "en"]),
        ("punjab", ["pa", "hi", "en"]),
        ("odisha", ["or", "hi", "en"]),
        ("orissa", ["or", "hi", "en"]),
        ("assam", ["as", "hi", "en"]),
        ("bihar", ["hi", "en"]),
        ("delhi", ["hi", "en"]),
        ("bengal", ["bn", "hi", "en"]),
        ("andhra", ["te", "en"]),
        ("tamil", ["ta", "en"]),
        ("uttar", ["hi", "en"]),
        ("madhya", ["hi", "en"]),
        ("goa", ["hi", "en"])
    ]

    /// Postal abbreviations, matched only as a whole word.
    private static let indiaCodes: [(String, [String])] = [
        ("tn", ["ta", "en"]),
        ("ka", ["kn", "en"]),
        ("kl", ["ml", "en"]),
        ("ts", ["te", "ur", "hi", "en"]),
        ("tg", ["te", "ur", "hi", "en"]),
        ("ap", ["te", "en"]),
        ("mh", ["mr", "hi", "en"]),
        ("gj", ["gu", "hi", "en"]),
        ("wb", ["bn", "hi", "en"]),
        ("pb", ["pa", "hi", "en"]),
        ("hr", ["hi", "pa", "en"]),
        ("od", ["or", "hi", "en"]),
        ("dl", ["hi", "en"]),
        ("br", ["hi", "en"]),
        ("rj", ["hi", "en"]),
        ("mp", ["hi", "en"]),
        ("jh", ["hi", "en"]),
        ("cg", ["hi", "en"]),
        ("ct", ["hi", "en"]),
        ("hp", ["hi", "en"]),
        ("jk", ["ur", "hi", "en"]),
        ("la", ["hi", "ur", "en"]),
        ("sk", ["ne", "hi", "en"]),
        ("tr", ["bn", "hi", "en"]),
        ("up", ["hi", "en"]),
        ("uk", ["hi", "en"]),
        ("py", ["ta", "en"]),
        ("ga", ["hi", "en"]),
        ("as", ["as", "hi", "en"]),
        ("ch", ["hi", "pa", "en"])
    ]

    private static let countries: [String: [String]] = [
        "US": ["en"], "GB": ["en"], "AU": ["en"], "CA": ["en", "fr"], "NZ": ["en"], "IE": ["en"],
        "ZA": ["en"], "NG": ["en"], "UG": ["en", "sw"],
        "AE": ["ar", "en"], "SA": ["ar", "en"], "QA": ["ar", "en"], "KW": ["ar", "en"],
        "BH": ["ar", "en"], "OM": ["ar", "en"], "EG": ["ar", "en"], "JO": ["ar", "en"],
        "LB": ["ar", "en"], "IQ": ["ar", "en"], "MA": ["ar", "fr"],
        "PK": ["ur", "en"], "BD": ["bn", "en"], "LK": ["si", "ta", "en"], "NP": ["ne", "hi", "en"],
        "MY": ["ms", "en"], "ID": ["id"], "SG": ["en", "zh-Hans", "ms", "ta"], "PH": ["fil", "en"],
        "TH": ["th"], "VN": ["vi"], "CN": ["zh-Hans"], "TW": ["zh-Hant"], "HK": ["zh-Hant", "en"],
        "MO": ["zh-Hant"], "JP": ["ja"], "KR": ["ko"],
        "DE": ["de"], "AT": ["de"], "CH": ["de", "fr", "it"], "FR": ["fr"], "BE": ["fr", "nl"],
        "ES": ["es"], "MX": ["es"], "AR": ["es"], "CO": ["es"], "CL": ["es"], "PE": ["es"],
        "BR": ["pt"], "PT": ["pt"], "IT": ["it"], "RU": ["ru"], "UA": ["uk"], "PL": ["pl"],
        "NL": ["nl"], "TR": ["tr"], "IR": ["fa"], "KE": ["sw", "en"], "TZ": ["sw", "en"]
    ]

    private static func country(from timeZone: String) -> String? {
        let zones: [String: String] = [
            "Asia/Kolkata": "IN", "Asia/Calcutta": "IN", "Asia/Dubai": "AE", "Asia/Karachi": "PK",
            "Asia/Dhaka": "BD", "Asia/Colombo": "LK", "Asia/Kathmandu": "NP",
            "Asia/Kuala_Lumpur": "MY", "Asia/Jakarta": "ID", "Asia/Singapore": "SG",
            "Asia/Manila": "PH", "Asia/Bangkok": "TH", "Asia/Ho_Chi_Minh": "VN", "Asia/Saigon": "VN",
            "Asia/Shanghai": "CN", "Asia/Taipei": "TW", "Asia/Hong_Kong": "HK",
            "Asia/Tokyo": "JP", "Asia/Seoul": "KR", "Asia/Riyadh": "SA", "Asia/Qatar": "QA",
            "Europe/London": "GB", "Europe/Paris": "FR", "Europe/Berlin": "DE", "Europe/Rome": "IT",
            "Europe/Madrid": "ES", "Europe/Moscow": "RU", "Europe/Kyiv": "UA", "Europe/Warsaw": "PL",
            "Europe/Amsterdam": "NL", "America/Sao_Paulo": "BR", "America/Mexico_City": "MX"
        ]
        return zones[timeZone]
    }
}

private struct WorkerPlaceFix {
    var country: String
    var area: String?
}

private final class WorkerLocator: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var authWait: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var fixWait: CheckedContinuation<CLLocation?, Never>?

    func place() async -> WorkerPlaceFix? {
        let status = await authorization()
        guard status == .authorizedAlways || status == .authorizedWhenInUse else { return nil }
        guard let location = await fix() else { return nil }
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        request.preferredLocale = Locale(identifier: "en_US")
        let items = try? await request.mapItems
        guard let item = items?.first else { return nil }
        let place = item.addressRepresentations
        let country = place?.region?.identifier ?? ""
        guard !country.isEmpty else { return nil }
        let parts = [
            place?.cityName,
            place?.cityWithContext,
            place?.cityWithContext(.full),
            place?.fullAddress(includingRegion: true, singleLine: true),
            item.address?.fullAddress,
            item.address?.shortAddress
        ].compactMap { $0 }
        let area = parts.joined(separator: ", ")
        return WorkerPlaceFix(country: country, area: area.isEmpty ? nil : area)
    }

    private func authorization() async -> CLAuthorizationStatus {
        manager.delegate = self
        let status = manager.authorizationStatus
        if status != .notDetermined { return status }
        return await withCheckedContinuation { continuation in
            authWait = continuation
            let current = manager.authorizationStatus
            if current != .notDetermined {
                authWait = nil
                continuation.resume(returning: current)
                return
            }
            manager.requestWhenInUseAuthorization()
        }
    }

    private func fix() async -> CLLocation? {
        await withCheckedContinuation { continuation in
            fixWait = continuation
            manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined, let wait = authWait else { return }
        authWait = nil
        wait.resume(returning: status)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let wait = fixWait else { return }
        fixWait = nil
        wait.resume(returning: locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard let wait = fixWait else { return }
        fixWait = nil
        wait.resume(returning: nil)
    }
}

struct WorkerLanguageScreen: View {
    var current: String
    var gate: Bool
    var onChoose: (String) -> Void

    @Environment(\.palette) private var palette
    @State private var query = ""
    @State private var picked = ""
    @State private var suggestedCodes = WorkerLanguageSuggestions.immediate()

    private var voice: String {
        if !picked.isEmpty { return picked }
        if !current.isEmpty { return current }
        return suggestedCodes.first ?? "en"
    }

    private var suggested: [WorkerLanguage] {
        suggestedCodes.compactMap(WorkerLanguage.find)
    }

    private var filtered: [WorkerLanguage] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return WorkerLanguage.all }
        return WorkerLanguage.all.filter {
            $0.native.localizedStandardContains(needle) || $0.english.localizedStandardContains(needle)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if gate {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(WorkerCopy.say(.choose, "en"))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(palette.ink)
                        if voice != "en" {
                            Text(WorkerCopy.say(.choose, voice))
                                .font(.title3.weight(.medium))
                                .foregroundStyle(palette.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                searchField
                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if !suggested.isEmpty {
                        section(WorkerCopy.say(.suggested, voice), suggested)
                    }
                    section(WorkerCopy.say(.all, voice), WorkerLanguage.all)
                } else if !filtered.isEmpty {
                    languageCard(filtered)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, gate ? 28 : 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background {
            if gate {
                Color.clear
            } else {
                palette.canvas
            }
        }
        .safeAreaInset(edge: .bottom) {
            if gate {
                Button {
                    guard !picked.isEmpty else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onChoose(picked)
                } label: {
                    Text(WorkerCopy.say(.next, picked.isEmpty ? voice : picked))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.onInverse)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(palette.inverse, in: Capsule())
                        .opacity(picked.isEmpty ? 0.35 : 1)
                }
                .buttonStyle(.plain)
                .disabled(picked.isEmpty)
                .padding(.horizontal, 22)
                .padding(.top, 8)
                .padding(.bottom, 6)
            }
        }
        .onAppear {
            if picked.isEmpty, !gate { picked = current }
        }
        .task {
            let next = await WorkerLanguageSuggestions.load()
            if next != suggestedCodes { suggestedCodes = next }
        }
        .navigationTitle(gate ? "" : WorkerCopy.say(.language, voice))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.body.weight(.medium))
                .foregroundStyle(palette.tertiary)
            TextField(WorkerCopy.say(.search, voice), text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(palette.ink)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(palette.line, lineWidth: 1)
        }
    }

    private func section(_ title: String, _ languages: [WorkerLanguage]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.secondary)
                .padding(.leading, 4)
            languageCard(languages)
        }
    }

    private func languageCard(_ languages: [WorkerLanguage]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(languages.enumerated()), id: \.element.id) { index, language in
                if index > 0 {
                    Rectangle()
                        .fill(palette.line)
                        .frame(height: 1)
                        .padding(.leading, 16)
                }
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    picked = language.code
                    if !gate { onChoose(language.code) }
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(language.native)
                                .font(.body.weight(.medium))
                                .foregroundStyle(palette.ink)
                            if language.native != language.english {
                                Text(language.english)
                                    .font(.caption)
                                    .foregroundStyle(palette.secondary)
                            }
                        }
                        Spacer(minLength: 12)
                        if picked == language.code || (picked.isEmpty && current == language.code) {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(palette.ink)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
