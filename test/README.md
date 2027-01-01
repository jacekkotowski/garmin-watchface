# Checks on a computer

Garmin's simulator needs a desktop and a Garmin login. These scripts need neither: they turn the Monkey C code
into JavaScript as it is and run it with a stand-in for the watch (`rt.js`). They show what the code draws and
does. They do not show how a real watch behaves.

```sh
npm install --no-save @markw65/prettier-plugin-monkeyc playwright
node mc2js.js face.js ../face/source ../shared                                   # the code as JavaScript
node shot.js face.js face.scenes.js face.png                                      # its screens as a picture
node mc2js.js strength.js ../strength/source ../shared ../link ../sport
node rules.test.js /path/to/apk-prisoner-15/app/assets/engine.js strength.js      # the watch's rules against the phone's
node page.js                                                                      # ../docs/preview.html
```
