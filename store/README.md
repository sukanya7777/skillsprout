# SkillSprout · Google Play release review

Prepared for the Android release. This is a draft for the developer to verify against the final installed bundle. No Play Console changes or uploads are included.

## English listing

**App name**  SkillSprout

**Operator and intended publisher**  Cherugondi Technologies Private Limited (organization)

**Short description**  Practise real-world skills through short lessons and hands-on Indian projects.

**Full description**

What would you like to learn? Write your first Python program, plan a product shoot with your phone or choose a skill of your own.

SkillSprout turns everyday decisions into seven short challenges. Try an answer, learn from the explanation and add your own idea to a project. Open Garden to review your progress and copy your finished plan.

Explore the tiffin project in English, Hindi or Telugu. With a working internet connection, create a course around your own learning goal, ask the AI tutor a question or review your draft. Listen to supported lessons on Android.

For adults aged 18 and over. Google sign-in is required. Progress stays on this device. AI features have usage limits and can make mistakes.

**Category**  Education · Free with optional Premium subscriptions on Android.

**Support**  teamintuition77@gmail.com

**Assets**  Use web/icon.png (512 × 512), store/feature.png (1024 × 500) and the two Flutter preview captures learn.png and lesson.png. Check them against the installed release with real fonts and replace any differing captures. No synthetic device frames or rankings.

## Before submitting

- Verify developer identity, public contact details, account standing, country distribution and any applicable trader declarations. Owner reports production access is available. Confirm for this app in Console.
- Register the Play app-signing SHA-1 under Android OAuth for in.skillsprout.app. Use a production Google OAuth audience and verify the brand and domain where requested. Test on a Play-installed release and an account outside the team.
- Deploy the current backend with HTTPS, a private persistent REPORT_DIR outside the web root, Google audience, allowed web origin and server-only Sarvam credentials. Review access logs, disk permissions, processor retention, abuse limits and credit usage. Each generation can use two additional moderation calls. Test prompts, responses and audio in supported languages, including unsafe requests, network failures and timeouts.
- Publish and check without login, including on mobile, the planned https://cherugonditech.site/privacy.html and https://cherugonditech.site/delete-account.html pages. Publish terms.html too. Only submit URLs after checking them. Use the privacy link in the store listing and deletion link in Data safety. Confirm developer identity, actual retention practices and legal text with the operator.
- Under App content declare restricted access. Supply reusable working reviewer access through Play Console only. Use a dedicated test identity compatible with Google sign-in and review from a new device and location. Verify no personal phone, invitation, one-time code, payment or regional restriction blocks review. Never commit credentials.
- Review instructions in English: open the privacy and terms links, confirm adult eligibility and terms, sign in using the supplied test account, choose Start lesson 1, select Staff at the office next door, type a project answer, save and inspect Garden. Try Create with “Photograph handmade jewellery”. Open the lesson flag to report content. Garden offers deletion and sign-out. Use disposable test data.
- Select 18+ only in Target audience and content. Review the option to restrict minors. Complete IARC accurately for educational and AI content. Review the actual Ads, Advertising ID, financial features, health, government, news, and all other forms shown in App content. This build has fictional business exercises and no financial transactions, regulated advice, health tracking or public social feed. Verify merged permissions and SDK disclosures before answering.
- Upload a newly signed release AAB, use Play App Signing and increment version code if already used. Do not submit the old practice bundle. Check target API 36 and current Console requirements, native 16 KB ELF and APK packaging alignment, and startup on a 16 KB Android emulator. Review pre-launch reports for crashes, navigation, contrast, text scaling and TalkBack. Test production login, safety reporting, sign-out, deletion, reinstall and account switching before rollout.

## Data safety worksheet

Verify each item against SDK disclosures, Sarvam terms, hosting logs and the actual release. Ephemeral processing still needs review in the form. Do not claim that nothing is collected.

| Data to assess | Purpose and handling |
| --- | --- |
| Google user ID, email, name and profile image if supplied | Authentication and account management. Token verified on the backend. ID scopes local storage. Verified email and subject are hashed for report handling. |
| Goals, lesson text, language, questions, drafts and other user-generated content | Optional learning features, moderation and speech synthesis. Processed through the backend and Sarvam. Confirm whether provider use qualifies for the service-provider exception before selecting sharing answers. |
| Reports and support messages | Optional safety and support. Excerpts and pseudonymous identifiers are stored privately. Email correspondence includes sender details. |
| Local answers, preferences, downloaded speech | Stored on device. Drafts or excerpts leave it when submitted to AI or reported. Optional course translation sends lesson text to Sarvam. |
| Device identifiers, diagnostics and network metadata | Inspect Google SDKs, server logs and providers for collection, retention and purposes. Verify encryption in transit for every service. |

## Operations

Monitor teamintuition77@gmail.com and the protected report directory. Inspect reports as untrusted text, investigate harmful outputs, improve filters and retest. Retain reports for at most 30 days under the cleanup process. Check cleanup on restart and monitor failures. Delete resolved support messages within 30 days of closure unless legally required otherwise. Do not include reports in long-lived backups.

For email deletion, verify ownership before removing data. From the server checkout with the service’s REPORT_DIR, use the following with a verified sender. The email is read from stdin and is not placed in command history.

```bash
read -r -s -p 'Verified email ' address
printf '%s' "$address" | node api/reports.mjs --verified-deletion
unset address
```

For changed or unverified addresses, use the authenticated Garden action to match the Google subject or investigate privately. Confirm completion and explain how to remove local copies. If profile storage or cloud sync is added, extend both deletion paths and policies before enabling it.

## Official review references

[App content](https://support.google.com/googleplay/android-developer/answer/9859455) · [Reviewer access](https://support.google.com/googleplay/android-developer/answer/15748846) · [User data](https://support.google.com/googleplay/android-developer/answer/10144311) · [AI content](https://support.google.com/googleplay/android-developer/answer/13985936) · [16 KB support](https://developer.android.com/guide/practices/page-sizes)

## Voice input before rollout

Review the Play Data safety audio declaration for optional user voice recordings sent to Sarvam for transcription. Confirm provider retention and processing terms before declaring ephemeral processing. Microphone access is optional and requested after the in-app notice.
