# Hey Granny 🌼

**Call Family More · Sarvam hackathon**

Grandma speaks Telugu. You usually type in English. Hey Granny lets either of you draft a note, check the translation and listen before opening WhatsApp. A conversation starter helps when you want to call but don't know where to begin.

This project adapts the command normalization and confirmation pattern from [Sakhi](https://github.com/sukanya7777/sakhi) at 5f1a429. The family check-ins, message editor and Sarvam backend were built for this edition.

## Try it in a minute

Open practice.html in Chrome, choose Try a sample, then Review message. The mango pickle note has prepared English, Hindi and Telugu versions. Practice mode uses no AI. Select matching languages to review your own text. Edit family to set a real phone number including country code. Leave it blank to practise without contacting anyone.

## Run with Sarvam

1. Install Node.js 22 or newer. No packages are required.
2. Clone this repository and enter the project folder.
3. Create a local .env file containing SARVAM_API_KEY= followed by your [Sarvam key](https://dashboard.sarvam.ai/). Keep it private.
4. Run npm start and open http://127.0.0.1:3210 in Chrome. Allow microphone access for recording. The configured badge only checks that the server has a key.
5. Select English and Telugu. Speak for up to 25 seconds, check the transcript and select Review message. Listen, go back to edit or open WhatsApp. Sending remains up to you.
6. Try “Call Ammamma” with Ammamma selected. Confirm the number before opening the dialler. Log completed calls manually with We spoke today.

## Sarvam features

| Feature | Service |
| --- | --- |
| Speak | Saaras v3 transcription of WebM audio |
| Clean up speech | Dictate instead of raw transcription |
| Review in another language | Sarvam Translate v1 |
| Conversational translation | Mayura v1 for English to the ten playback languages |
| Listen | Bulbul v3 |
| Make it warmer | Sarvam 105B |
| Conversation starter | Sarvam 105B Conversations |
| Review warning | Sarvam Prism checks the outgoing draft for possible credentials. It can miss things. Never enter secrets. |

The language selectors cover Assamese, Bengali, Bodo, Dogri, Gujarati, Hindi, Kannada, Kashmiri, Konkani, Maithili, Malayalam, Manipuri, Marathi, Nepali, Odia, Punjabi, Sanskrit, Santali, Sindhi, Tamil, Telugu, Urdu and English. Playback is offered for Bengali, Gujarati, Hindi, Kannada, Malayalam, Marathi, Odia, Punjabi, Tamil, Telugu and English. The interface is in English. Direct call phrases are limited to English, Hindi, Hinglish and Telugu patterns using the selected contact's exact name. See [Sarvam docs](https://docs.sarvam.ai/) for API availability.

## Privacy and testing

Family entries and call dates use browser storage. Live requests send audio and message content to Sarvam. WhatsApp receives the number and draft when opened. The local server has no user authentication. Add access controls and rate limits before exposing a funded key online. Static hosting only runs practice mode.

Run npm test for mocked API and command tests. Live behavior depends on model access, credits and browser support. Run node build.js after UI changes to regenerate practice.html.
