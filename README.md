# SkillSprout · Learn any skill, one project at a time

[Try SkillSprout](https://app.cherugonditech.site/) · [Download the 1:54 submission demo (MP4)](https://raw.githubusercontent.com/sukanya7777/skillsprout/main/docs/SkillSprout-Demo.mp4) · [Read the completed shoot plan](docs/shoot-plan.txt)

“I want to learn photography” is a good New Year’s resolution. “Tomorrow I’ll take three clear photos of a maker’s bangles using my phone and a window” gives you somewhere to start.

SkillSprout helps adults turn a goal into seven short lessons in a language they choose. Each lesson asks for a decision, explains the answer and invites the learner to make something. By the end, their own work forms a project they can copy and use.

Built for the **Learn a New Skill** track of the Sarvam hackathon by Cherugondi Technologies Private Limited.

## Submission demo

The first 14 seconds introduce the learner’s problem and voice input. At 0:14, watch a Python course take shape. At 0:39, compare a starter lesson in Telugu, Hindi and English. At 0:57, follow a learner through a photography project and see the finished shoot plan. The demo uses earlier app footage. Voice recognition and saved-course translation are described in the captions.

## Original 60-second cut

| Time | What happens |
| --- | --- |
| 0–15 s | A learner asks for Python. Sarvam generates a roadmap. The first challenge uses a purchase at a Delhi market to explain variables. |
| 15–24 s | The same starter challenge appears in Telugu, Hindi and English. |
| 24–60 s | A learner tries direct flash, discovers why a curtain works better, then completes a seven-part photography plan for a Jaipur jewellery maker. |

The film combines a course creation recording with captures from the Flutter practice flow. The three-language starter and photography project use authored lessons. The music is instrumental. [Download the MP4](https://raw.githubusercontent.com/sukanya7777/skillsprout/main/docs/SkillSprout-60s.mp4).

<p align="center">
<img src="docs/te.png" width="30%" alt="Telugu lesson about choosing a first customer">
<img src="docs/hi.png" width="30%" alt="The same customer challenge in Hindi">
<img src="docs/en.png" width="30%" alt="The English version of the customer challenge">
</p>

## Try your own goal

1. Sign in with Google. Open **Create**, choose your language and level, and enter a goal. Try “Help me make a family budget in a spreadsheet.”
2. Generate your course and start the first lesson. Try a different option if your first answer misses the mark.
3. Ask Sprout a question, write a project note and request feedback on the draft. Choose **Save & finish**.
4. Complete all seven lessons. Open **Garden** and select **Copy project** to take your work with you.

Progress stays on this device, separated by account. Copy your project before clearing app data. The standalone practice test uses **Explore** in place of **Create**.

## Speak a goal or change lesson language

In **Create → Speak your goal**, start recording, speak for up to 15 seconds and stop. Choose **Transcribe** to send the audio to Saaras v4. Check the editable text, select the lesson language and generate a course. Cancel discards audio. Typing works without microphone permission.

In **Learn → Translate course**, choose a language for a saved custom course. Mayura v1 translates the seven lessons, choices, explanations and assignments. The original goal remains the course title. Answers and progress belong to the same project across languages. Notes stay as written and are excluded from translation. Switch back with **English (original)** or the corresponding source language.

English courses support Hindi, Telugu, Tamil, Bengali, Gujarati, Kannada, Malayalam, Marathi, Punjabi and Odia. Courses in these ten languages can be translated to English. The built-in starter uses its own English, Hindi and Telugu versions.

The authenticated routes are `/api/transcribe` and `/api/translate`. Deploy the API and Nginx changes with the client. With account limits enabled, Free includes 10 voice transcriptions and 3 course translations per month. Premium includes 100 and 30 respectively. Reopening a saved language uses no requests.

## Where Sarvam fits

- **Sarvam-105B** turns the goal, experience level and lesson language into seven structured challenges. The server checks the lesson count, answer options and correct indices.
- **Ask Sprout** sends the current lesson and a question for contextual tutoring. **Review my draft** sends the assignment and learner’s draft for specific feedback.
- **Bulbul v3** reads lesson text aloud on supported Android language configurations. Course generation offers English and 22 Indian languages. Speech and interface translation cover a smaller set.
- The Node API authenticates requests, screens content and keeps the Sarvam key off the device. Avoid putting personal information in learning prompts.

## Run locally

Use the same Google Cloud project for the Web application client and the Android client for `in.skillsprout.app`. Register the installed build’s signing SHA-1, including a separate Play signing registration when applicable. Add the exact browser origin to the Web client, including `http://127.0.0.1:3210` for local development. Use the Web client ID as the audience on both platforms. No client secret is required.

Install Flutter 3.35.7 and Node 22. Set GOOGLE_WEB_CLIENT_ID in the shell and keep SARVAM_API_KEY in an ignored .env file. Run from the root.

```sh
npm ci --prefix api --ignore-scripts
flutter pub get
flutter build web --no-web-resources-cdn --dart-define=API=http://127.0.0.1:3210 --dart-define=GOOGLE_WEB_CLIENT_ID="$GOOGLE_WEB_CLIENT_ID"
node --env-file=.env api/server.mjs
```

Open http://127.0.0.1:3210. The backend verifies Google ID tokens at /api/session and on each AI request. The token stays in memory and expiry requires sign-in again. Garden includes sign-out. Data stays local per Google subject. Older anonymous work is not assigned to an account.

## Verify the journey

Run from the repository root after installing dependencies.

```sh
flutter analyze
flutter test
flutter test --dart-define=API=https://example.invalid test/journey_test.dart
node --test api/*.test.mjs infra/template.test.mjs
node store/pages.mjs --check
```

The [journey test](test/journey_test.dart) starts at the learner home screen. It checks language changes, retrying a challenge, seven saved notes, clipboard output and completion after reopening. The second run uses a mock HTTP client for course creation, tutoring and feedback. Neither run signs in to Google or spends Sarvam credits.

For a live check, sign in on a fresh device, generate a new course, request a tutor reply and feedback, and compare the exported project with the seven notes. On Android, check narration and test purchases separately with a Play license tester.

## Deployment

The Flutter client lives in `lib/`, the Node service in `api/` and the PostgreSQL and Nginx configuration in `deploy/`. Configure the HTTPS origin with `WEB_ORIGIN`. The Android package is `in.skillsprout.app`. Set the GitHub Actions variables `GOOGLE_WEB_CLIENT_ID`, `SKILLSPROUT_API` and store the Android public SDK key as the Actions secret `REVENUECAT_GOOGLE_API_KEY` for manual release builds.

Keep server credentials, billing secrets, reviewer configuration and signing keys outside Git. Android Premium uses Google Play and RevenueCat. See [deployment settings](deploy/compose.yaml), [privacy](https://app.cherugonditech.site/privacy.html) and the [Play release worksheet](store/README.md). After editing `assets/legal.json`, regenerate the policy pages with `node store/pages.mjs`.
