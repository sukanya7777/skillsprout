# 🌱 SkillSprout

**Learn by doing, one Indian story at a time.**

You run a lunch counter in Madhapur, Hyderabad. A nearby office needs 40 tiffins by noon. Your kitchen can make 25. What do you promise the customer?

SkillSprout turns decisions like this into short lessons and a project you can keep. Built for the **Learn a New Skill** track of the Sarvam hackathon.

<p align="center">
  <img src="docs/learn.png" width="310" alt="SkillSprout roadmap for Hyderabad Tiffin Co.">
  <img src="docs/lesson.png" width="310" alt="Choose a customer and add an answer to your project">
</p>

[Open the live app](https://sukanya7777.github.io/skillsprout/) · [Privacy](https://sukanya7777.github.io/skillsprout/privacy.html)

The public practice build includes 14 lessons. Choose **Explore → Add to Learn** for an English product photography project set in Jaipur. Work through lighting, framing, scale and colour, then copy a shot list from Garden. Choose **Garden → Privacy & local data** to erase progress.

## Try the starter course

1. Pick English, हिन्दी or తెలుగు on the Learn tab.
2. Start **Hyderabad Tiffin Co.** Choose your first customer, plan a two-dish menu, calculate costs, set a price, negotiate a bulk order and test demand.
3. In lesson seven, change the number of boxes and their price to see the day's result after costs. The figures are fictional.
4. Open Garden to revisit your work and copy your seven answers as a business plan.

The bundled lessons need no account or API key. Progress and drafts you finish are stored on this device. Clearing app or browser data removes them.

## Sarvam mode

| Feature | How it works |
| --- | --- |
| Create | Enter a goal, level and lesson language. Sarvam 105B drafts seven lessons. The server checks the response structure before returning it. |
| Ask Sprout | Ask a question about the current lesson or request feedback on a draft. |
| Listen | Bulbul v3 reads a lesson and question on Android for supported languages. |

The custom course menu offers English and 22 Indian languages. Availability and quality vary. The bundled course has three language versions. Some navigation and feedback text remains in English. Generated content can contain errors. Live responses require a valid server key and have not been verified in this build.

## Run locally

Use Flutter 3.35.7 with Dart 3.9, Android SDK or Chrome, and Node.js 22 for the optional API. From the repository root run

```sh
flutter pub get
flutter run -d chrome
```

For Android, start a device or emulator and run `flutter run`. A debug APK and web bundle are produced by successful [SkillSprout CI runs](https://github.com/sukanya7777/skillsprout/actions/workflows/skillsprout.yml). These are development builds.

### Enable the AI features on web

Create a private local `.env` containing `SARVAM_API_KEY=your_key_here`. The following commands serve the web build and API together. Open http://127.0.0.1:3210 after startup.

```sh
flutter build web --no-web-resources-cdn --dart-define=API=http://127.0.0.1:3210
node --env-file=.env api/server.mjs
```

For a connected Android build, point `flutter run --dart-define=API=https://your-host.example` at your HTTPS server origin without a trailing slash. The server listens on loopback by default. Set HOST and PORT for your deployment environment. No public backend is provisioned here.

### Privacy and limits

The API sends the submitted topic, lesson text, questions or drafts to Sarvam as needed. Keep private data out of prompts. Keep the key on the server. The server is a local demo with a shared 60-request hourly limit per process. Add authentication, per-user quotas and spending controls before exposing it publicly.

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

## Deploy an AWS beta

The static deployment runs independently of the AI service. The beta backend uses a Lambda Function URL, SSM Parameter Store and a DynamoDB table for daily counters. Learning progress stays on the device. AWS usage is billed separately from Indus.

1. Configure a named AWS CLI profile for the intended account. Install Node 22 and AWS CLI v2. Review the generated CloudFormation template with `node infra/template.mjs`.
2. Run `AWS_PROFILE=your-profile EXPECTED_ACCOUNT=your-account-id bash infra/deploy.sh --set-key`. The script verifies the account before prompting privately for the Indus key. It sets or replaces the SecureString at `/skillsprout/sarvam` in Mumbai by default. Omit the flag to reuse that parameter. The script refuses the default profile.
3. Test a small tutor request against the printed origin. Set the repository Actions variable `SKILLSPROUT_API` to that HTTPS origin without a trailing slash. Never put a key in that variable. Run **Publish SkillSprout** and **Build Android release** manually to connect those builds.
4. Monitor billing in both consoles. This is a public demo endpoint with no user authentication. Daily quotas are 200 units overall and 30 per hashed IP, resetting at UTC midnight. Generating a course costs five internal units and other requests cost one. These units do not measure credits. Counter records expire after two days, subject to DynamoDB cleanup delays. CORS restricts browser access but cannot stop direct clients. Add authenticated access and abuse protection before production.
5. To retire the beta, remove the repository variable, rebuild the clients, delete the skillsprout-beta stack and remove the separate SSM parameter when no longer needed.

## Android

The workflow produces unsigned artifacts for local signing. Keep signing materials outside the checkout. The practice build uses application ID `in.skillsprout.app` and version 0.2.0 (2). Increment the build number before another Play upload. A connected AI edition needs content safety and in-app reporting review before Play submission.
