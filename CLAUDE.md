# For Claude

- **After every change to the apps run `./build.sh` and commit `dist/` in the same commit.** The user
  installs from fixed links to `dist/` on `main`. Never rename or move those files.
  `./build.sh check` must say "up to date" before a push.
- The signing key is `garmin-watchface/developer_key.der` in the private repository
  `apk-signing-keys`. Never make a new one, never commit it here, never print it.
- If an app changes, raise `version` in its `manifest.xml`, `manifest-beta.xml` and `manifest-store.xml`.
- `strength/source/Rules.mc` mirrors `engine.js` of Prisoner 15. Change both together.
- The user sees very badly: large, few things on a screen; short, simple steps in the answers.
- Where the installation stands: `docs/INSTALL_LATER.md`.
