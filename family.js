const DEV_DIGITS = '०१२३४५६७८९';

export function normalize(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/़/g, '')          // nukta: फ़ोन -> फोन
    .replace(/ँ/g, 'ं')    // chandrabindu -> anusvara: हाँ -> हां
    .replace(/[०-९]/g, d => String(DEV_DIGITS.indexOf(d)))
    .replace(/[।,.!?;:'"“”‘’()\[\]]/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
}
export const languages = {
 en:'English', te:'తెలుగు', hi:'हिन्दी', ta:'தமிழ்', kn:'ಕನ್ನಡ', ml:'മലയാളം',
 mr:'मराठी', bn:'বাংলা', gu:'ગુજરાતી', pa:'ਪੰਜਾਬੀ', od:'ଓଡ଼ିଆ',
 as:'অসমীয়া', ur:'اردو', ne:'नेपाली', kok:'कोंकणी', ks:'کٲشُر', sd:'سنڌي', sa:'संस्कृतम्',
 sat:'ᱥᱟᱱᱛᱟᱲᱤ', mni:'ꯃꯤꯇꯩꯂꯣꯟ', brx:'बड़ो', mai:'मैथिली', doi:'डोगरी'
}
export function isCall(text, name){
 const command = normalize(text)
 return ['call '+name, name+' ko call karo', name+' को कॉल करो',name+' కి కాల్ చేయి']
   .some(s=>normalize(s)===command)
}
export const sample = {
 en:'I made your favourite mango pickle today. Can we talk tonight?',
 te:'ఈ రోజు నీకు ఇష్టమైన మామిడికాయ పచ్చడి చేశాను. ఈ రాత్రి మాట్లాడుకుందామా?',
 hi:'आज मैंने तुम्हारा पसंदीदा आम का अचार बनाया। क्या हम आज रात बात कर सकते हैं?'
}

export const spoken='en te hi ta kn ml mr bn gu pa od'.split(' ')
