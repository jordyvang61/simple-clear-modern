# Simple Clear Modern

A clean digital watch face for Garmin watches. It puts the time, the weather and your health stats on one screen, easy to read at a glance.

![The watch face twice. Awake, it shows notifications, battery, date, day, weather, a large 10:09 AM, heart rate, steps, Body Battery and stress. Dimmed, it shows only the time, date and day in grey.](pictures/awake-and-dimmed.png)

*Left: awake. Right: the dimmed always-on view. The pictures on this page are drawn from the face's own fonts, icons and positions, with sample readings.*

**On this page:** [Why I made it](#why-i-made-it) · [What it shows](#what-it-shows) · [Supported watches](#supported-watches) · [Get it](#get-it) · [Customize it](#customize-it) · [For developers](#for-developers) · [Credits](#credits) · [Licence](#licence)

## Why I made it

I'm not a big fan of the watch faces that come with Garmin watches. There are a lot of good community-made ones too, but none of them was exactly what I was looking for. So I made my own, around a few principles:

- **Simple.** The things I check most, and nothing else.
- **A modern, clean font.** One rounded typeface, in white on black, for everything.
- **Custom icons that belong together.** One full set, drawn to match the font, so you can tell what each number is without a label.

A shout-out to [GLANCE](https://apps.garmin.com/apps/07ae0f49-7240-4475-a229-4507e8035fae) by MobileDriveway. I used it for a long time, and a lot of its layout and principles inspired this one.

It started as a personal project. I liked how it turned out, so I made it more customizable and got it working on more watches, in case someone else likes it too. It's completely free and open. I'm not trying to make money from it, and you're welcome to use it, change it and share it.

## What it shows

- **Top:** notifications, watch battery, date, day, weather and temperature.
- **Middle:** the time, as big as it fits.
- **Bottom:** heart rate, steps, Body Battery and stress. You can change all of these.

When an AMOLED screen dims, only the time, date and day stay, in the same places. You can center them or show less. Solar screens don't dim, so they keep the full face.

If the watch has no recent reading, you see dashes and a grey icon instead of an old number.

## Supported watches

| Family | Models |
|---|---|
| Venu | Venu 2, 2S and 2 Plus, Venu 3 and 3S, Venu 4, Venu X1, Venu Sq 2 |
| vívoactive | 5 and 6 |
| Forerunner | 70, 165, 170, 255, 265, 570, 955, 965 and 970, including S and Music versions |
| fēnix | 7, 7 Pro, 8, 8 Pro, 9, 9 Pro and E, including S, X and Solar versions |
| epix | Gen 2 and Pro |
| Enduro | 2, 3 and 4 |
| Instinct | 3 AMOLED |
| MARQ | Gen 2 and Gen 3 |
| Descent | G2 and Mk3 |
| Approach | S50, S70 and S72 |
| D2 | Air X10, Mach 1, Mach 2 and Mach 2 Pro |

Older watches, and the Instinct 3 Solar and Instinct E, aren't supported.

Version 2.0.0 ran in Garmin's simulator on all 72 watch entries behind this list, with nothing cut off or overlapping, and its Customize menu was checked on 10 of them. Version 2.1.0 only adds choices for the dimmed screen. It builds for all 72, and those choices were checked in the simulator on a few round AMOLED watches. On a real watch, version 2.0.0 has been tried on a Venu 3.

## Get it

Simple Clear Modern isn't in Garmin's Connect IQ Store, and there's no ready-made download. You need to [build it](#build-it) on a Windows PC, or have someone build it for you. You end up with one `.prg` file made for your model of watch.

To put that file on the watch:

1. Plug the watch into the computer with its cable. If it only charges, unplug it and plug it back in.
2. Copy the `.prg` file into the watch's `GARMIN/Apps` folder.
3. Unplug the watch and give it a moment to install the face.
4. Hold the watch face (or hold the **UP** / **MENU** button), choose **Watch Face**, and pick **Simple Clear Modern**.

The face reads your stats on the watch and shows them there. It doesn't have permission to use the internet, so it can't send them anywhere.

## Customize it

![Two customized examples. A round watch with a 24-hour time and five fields: heart rate, distance, floors, Body Battery and sunset. A square-cornered Venu X1 with the starting layout.](pictures/customized-and-square.png)

*Left: a customized layout with five fields. Right: the starting layout on a Venu X1.*

Open the watch face list as in step 4 above, go to Simple Clear Modern, and choose the edit icon or **Customize**. You can change:

- **The fields below the time.** Up to three under the time and two in the bottom row.
- **Time format.** 12-hour with or without AM/PM, 24-hour, or whatever the watch is set to.
- **Date format.** Day, month or year first.
- **Dimmed screen.** The time with the date and day, with just one of them, or on its own.
- **Dimmed layout.** Keep the date and day where they are when awake, or center whatever is showing.
- **Reset everything.** Brings the original layout back.

The 14 fields are heart rate, steps, Body Battery, stress, calories, intensity minutes, floors, distance, sleep score, recovery time, breathing rate, blood oxygen, rain chance, and sunrise/sunset. Fields your watch can't read are left out of the menu, and so are the two dimmed choices on solar watches.

Each row takes at most one field with a long number (steps, calories, intensity minutes, distance or sunrise/sunset), so the text always fits inside the edge.

---

## For developers

The face is written in [Monkey C](https://developer.garmin.com/connect-iq/monkey-c/), Garmin's language for watch apps. It needs Connect IQ API level 5.0 or newer.

### Build it

The build and install scripts are for Windows. Run every command below in PowerShell from the top folder of this repository.

1. **Get the code.** Clone this repository, or choose **Code > Download ZIP** and unpack it.
2. **Install the tools.** You need Java 11 or newer and Garmin's [SDK Manager](https://developer.garmin.com/connect-iq/sdk/). In the SDK Manager, download an SDK, set it as current, and download the Venu 3, Venu 3S, Forerunner 265 and Forerunner 265S. The script builds for all four.
3. **Make a developer key,** if you don't have one. Keep it private and out of the repository. With [OpenSSL](https://openssl-library.org/), which comes with Git for Windows in Git Bash, run:

   ```
   openssl genrsa -out developer_key.pem 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
   ```

4. **Build:**

   ```powershell
   powershell -ExecutionPolicy Bypass -File watch-face-app\tools\build.ps1 -Key C:\path\to\developer_key.der
   ```

   The files go into `watch-face-app\ready`. Without `-Key`, the script looks for `Tools\Garmin-developer-key\developer_key.der` in your user folder. Windows often blocks scripts, and `-ExecutionPolicy Bypass` allows this one run.
5. **Install.** Plug the watch in and run the command below, or copy the file yourself as described in [Get it](#get-it).

   ```powershell
   powershell -ExecutionPolicy Bypass -File watch-face-app\tools\install.ps1
   ```

To build for a different set of watches, change `$watches` in `build.ps1`. If a watch in that list isn't downloaded, its line says FAILED and the others still build. To install on a new one with the script, add it to `$map` in `install.ps1` too.

### Project layout

| Path | What it is |
|---|---|
| `watch-face-app/source` | The code |
| `watch-face-app/manifest.xml` | Supported watches, permissions and version |
| `watch-face-app/resources` | The text and the launcher icon |
| `watch-face-app/resources-*` | Generated fonts and icons, one folder for each screen size |
| `watch-face-app/scenes` | Fixed readings for layout tests |
| `watch-face-app/test-*.jungle` | One test build for each scene |
| `watch-face-app/tools` | The scripts, the font and the icon drawings |
| `pictures` | The pictures on this page |

### Change it

- **Add a field:** give it a number, name and icons in `Slots.mc`, and a reading in `Stats.mc`. The starting fields are `DEFAULTS` in `Slots.mc`.
- **Rename it:** change `AppName` in `watch-face-app/resources/strings/strings.xml`.
- **Update an installed copy:** keep the `id` in `manifest.xml`, so the new version replaces the old one. If you publish your own version, give it a new `id`.
- **Change the font or icons:** edit the sizes in `tools/fonts.py` and `tools/icons.js`, or the drawings in `tools/icons`, `tools/icons-solar` and `tools/icons-solar-small`. Then, from the top folder:

  ```
  pip install pillow
  npm install @resvg/resvg-js
  python watch-face-app/tools/fonts.py watch-face-app/tools/GoogleSansFlex-subset.ttf watch-face-app
  node watch-face-app/tools/icons.js watch-face-app .
  python watch-face-app/tools/solar.py watch-face-app
  ```

### Test it

- **In the simulator:** build with one of the `test-*.jungle` files instead of `monkey.jungle`. Each shows fixed readings, such as the widest possible numbers or no readings at all.
- **Without the simulator:** `python watch-face-app/tools/fit.py` works out the tightest case for every row on every screen size. It needs NumPy and Pillow.

Changes between versions are in the [changelog](CHANGELOG.md).

## Credits

- Made with [Claude](https://claude.com/claude-code), using Claude Opus 5.6.
- Inspired by [GLANCE watch face](https://apps.garmin.com/apps/07ae0f49-7240-4475-a229-4507e8035fae) by MobileDriveway.
- The font is [Google Sans Flex](https://github.com/googlefonts/googlesans-flex), used under the [SIL Open Font License](watch-face-app/tools/OFL.txt).

## Licence

Free and open under the [MIT License](LICENSE). Use it, change it and share it however you like, as long as you keep the licence notice. The font, and the font images made from it, stay under their own [Open Font License](watch-face-app/tools/OFL.txt).

Simple Clear Modern is an independent project. It isn't made, endorsed or supported by Garmin. Garmin, Connect IQ, Body Battery and the watch names are trademarks of Garmin Ltd. or its subsidiaries.
