# 🌱 SkillSprout

Operated by Cherugondi Technologies Private Limited.

**Learn by doing, one Indian story at a time.**

You run a lunch counter in Madhapur, Hyderabad. A nearby office needs 40 tiffins by noon. Your kitchen can make 25. What do you promise the customer?

SkillSprout turns decisions like this into short lessons and a project you can keep. Built for the **Learn a New Skill** track of the Sarvam hackathon.

<p align="center">
  <img src="docs/learn.png" width="310" alt="SkillSprout roadmap for Hyderabad Tiffin Co.">
  <img src="docs/lesson.png" width="310" alt="Choose a customer and add an answer to your project">
</p>

[Open the live app](https://sukanya7777.github.io/skillsprout/) · [Privacy](https://sukanya7777.github.io/skillsprout/privacy.html)

The earlier public practice build includes 14 lessons. Choose **Explore → Add to Learn** for an English product photography project set in Jaipur. Work through lighting, framing, scale and colour, then copy a shot list from Garden. Choose **Garden → Privacy & local data** to erase progress.

## Try the starter course

1. Pick English, हिन्दी or తెలుగు on the Learn tab.
2. Start **Hyderabad Tiffin Co.** Choose your first customer, plan a two-dish menu, calculate costs, set a price, negotiate a bulk order and test demand.
3. In lesson seven, change the number of boxes and their price to see the day's result after costs. The figures are fictional.
4. Open Garden to revisit your work and copy your seven answers as a business plan.

The previous public practice release requires no account. The next build requires Google sign-in. Progress and drafts you finish are stored on this device. Clearing app or browser data removes them.

## Sarvam mode

| Feature | How it works |
| --- | --- |
| Create | Enter a goal, level and lesson language. Sarvam 105B drafts seven lessons. The server checks the response structure before returning it. |
| Ask Sprout | Ask a question about the current lesson or request feedback on a draft. |
| Listen | Bulbul v3 reads a lesson and question on Android for supported languages. |

The custom course menu offers English and 22 Indian languages. Availability and quality vary. The bundled course has three language versions. Some navigation and feedback text remains in English. Generated content can contain errors. Live responses require a valid server key and have not been verified in this build.

## Google-only sign-in

Use the same Google Cloud project for the Web application client and the Android client for `in.skillsprout.app`. Register the installed build’s signing SHA-1, including a separate Play signing registration when applicable. Add the exact browser origin to the Web client, including `http://127.0.0.1:3210` for local development. Use the Web client ID as the audience on both platforms. No client secret is required.

Install Flutter 3.35.7 and Node 22. Set GOOGLE_WEB_CLIENT_ID in the shell and keep SARVAM_API_KEY in an ignored .env file. Run from the root.

```sh
npm ci --prefix api --ignore-scripts
flutter pub get
flutter build web --no-web-resources-cdn --dart-define=API=http://127.0.0.1:3210 --dart-define=GOOGLE_WEB_CLIENT_ID="$GOOGLE_WEB_CLIENT_ID"
node --env-file=.env api/server.mjs
```

Open http://127.0.0.1:3210. The backend verifies Google ID tokens at /api/session and on each AI request. The token stays in memory and expiry requires sign-in again. Garden includes sign-out. Data stays local per Google subject. Older anonymous work is not assigned to an account.

### Privacy and limits

The API sends the submitted topic, lesson text, questions or drafts to Sarvam as needed. Keep private data out of prompts. Keep the key on the server. The server is a local demo with a shared 60-request hourly limit per process. Add per-user quotas and spending controls before exposing it publicly.

## Development

| Path | Purpose |
| --- | --- |
| lib/main.dart | Flutter screens, progress, project export and API calls |
| assets/tiffin.json | Seven authored scenarios with English, Hindi and Telugu text |
| android/ | Android application and audio bridge |
| web/ | Web entry point and install metadata |
| api/ | Node service and mocked Sarvam tests |
| test/ | Flutter interaction tests |

```sh
flutter analyze
flutter test
node --test api/server.test.mjs infra/template.test.mjs
```

## EC2 deployment settings

Run the Node service behind HTTPS on loopback. Set GOOGLE_WEB_CLIENT_ID, WEB_ORIGIN (the exact website origin) and SARVAM_API_KEY on the server. In Actions set only GOOGLE_WEB_CLIENT_ID and SKILLSPROUT_API (public HTTPS origin without a trailing slash) as variables. The earlier anonymous Lambda deployment is disabled. The publish and release workflows require both variables. CI builds without them remain locked.

## Android

The workflow produces unsigned artifacts for local signing. Keep signing materials outside the checkout. The practice build uses application ID `in.skillsprout.app` and version 0.2.0 (2). Increment the build number before another Play upload. A connected AI edition needs content safety and in-app reporting review before Play submission.

## Google Play preparation

See the [store listing, Data safety worksheet and review steps](store/README.md). The Google-only build is intended for adults 18+. Open the policy pages before sign-in or in Garden. Garden → Delete account removes server reports and this account’s work on the current device, then signs out. It cannot remove copies on other devices. After editing assets/legal.json run `node store/pages.mjs` to regenerate the public pages.

AI requests pass through Sarvam safety checks. Lesson reports go to a private server directory. Set REPORT_DIR to persistent storage outside the public site and review the operations section before launch.
