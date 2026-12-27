# Login and diamonds: setup

The code is ready. These steps connect it to the Firebase project `ramayan-journey`.

1. Choose the app ID (package name), for example `com.yourname.ramayan`.
2. Firebase console > Project settings > Add app > Android. Use that ID and add
   the SHA-1 of your signing key.
3. Authentication > Sign-in method: enable Google. Copy the Web client ID.
4. Firestore Database: create it (production mode, region asia-south1).
5. Firestore > Rules: paste all of `firestore.rules`, then Publish.
6. Put the Web API key and Web client ID in `scripts/online/firebase_config.gd`.
7. Android: install the Godot plugin `GodotGoogleSignIn`, turn on
   "Use Gradle Build", turn on the Internet permission, then export the APK.

The rules have not been run against a real Firestore yet. Test them after
publishing: sign in, claim the daily reward, and check the balance in the console.

If you add a mission, add its id to `missions()` in the rules and publish again.

## Diamonds
Mission 10, chapter 25, whole story 100, daily 5-30. Revive costs 20.

## Known limits
- The game runs on the phone, so the server cannot prove a mission was played.
  Each reward can still be taken only once per account.
- War tab progress is kept per user on the phone only, not in the cloud.
- There is no "Delete account" button yet. Google Play requires one.
