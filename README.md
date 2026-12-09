# FLwatch

**Your glucose on iPhone, Apple Watch, the Lock Screen and in the car.**

FLwatch displays blood glucose readings from Abbott FreeStyle Libre 2, Libre 3 and Libre 3+ sensors, as well as Dexcom G6 / G7 / ONE+ sensors, on your iPhone and Apple Watch. Readings come from the LibreLinkUp cloud, Dexcom Share, or a **direct Bluetooth connection to Libre 3 and Libre 3+ sensors**.

FLwatch is free and open source.

🌐 **Homepage, download and usage instructions: [flwatch.app](https://flwatch.app/)**

<p align="center">
  <img src="https://flwatch.app/assets/img/iphone-01@2x.png" alt="FLwatch on iPhone" width="32%">
  <img src="https://flwatch.app/assets/img/iphone-02@2x.png" alt="FLwatch on iPhone" width="32%">
  <img src="https://flwatch.app/assets/img/iphone-05@2x.png" alt="FLwatch on iPhone" width="32%">
</p>
<p align="center">
  <img src="https://flwatch.app/assets/img/watch-02@2x.png" alt="FLwatch on Apple Watch" width="30%">
  <img src="https://flwatch.app/assets/img/watch-04@2x.png" alt="FLwatch on Apple Watch" width="30%">
</p>

> [!WARNING]
> **Not for treatment decisions.** The information provided by this app and its extensions must not be used for treatment or insulin dosing decisions. Always rely on your glucose monitoring system and consult a healthcare professional when making medical decisions.

---

## Highlights

- **Direct Bluetooth to Libre 3 / Libre 3+**: no cloud and no extra hardware. Includes critical-low and signal-loss alerts, warm-up status, remaining sensor life and replacement reminders.
- **Leave your iPhone behind during exercise**: in workout mode, the Apple Watch can receive Libre 3 / Libre 3+ readings directly from the sensor.
- **Workout mode for every provider**: follow your glucose graph during exercise with a workout-specific low-glucose alert.
- **Everywhere you look**: Home Screen, Lock Screen and StandBy widgets, Live Activities, watch face complications, the watch Smart Stack and CarPlay.
- **Insulin tracking**: log doses on iPhone or with Siri and Shortcuts, and see insulin on board (IOB) and insulin activity graphs.
- **Your data stays yours**: export glucose and insulin to Apple Health, or to your own Nightscout server when using the direct Libre 3 connection.

## Widgets

Home Screen widgets in small, medium and large sizes, in light and dark mode:

<p align="center">
  <img src="docs/images/widgets/small.png" alt="Small graph widget in light and dark mode" width="60%">
</p>
<p align="center">
  <img src="docs/images/widgets/medium.png" alt="Medium graph widget in light and dark mode" width="100%">
</p>
<p align="center">
  <img src="docs/images/widgets/large.png" alt="Large full graph widget in light and dark mode" width="100%">
</p>

- Current glucose, trend arrow and the change since the previous reading
- Insulin on board, with a warning sign when it is zero
- Time since the last reading
- Buttons to refresh and to open FLwatch on the insulin entry screen
- The large widget adds the time in range, the minimum, average and maximum of the last six hours, and the time of the last dose

The Lock Screen Live Activity shows the same information with the glucose graph:

<p align="center">
  <img src="docs/images/widgets/live-activity.png" alt="Live Activity on the Lock Screen" width="60%">
</p>

## What's new in 3.1.7

- Log basal insulin injections and export them to Apple Health and Nightscout, without affecting IOB.
- New Live Activity layout without a graph, with larger numbers and an optional timer.
- Libre 3 pairing: "Take over" is now the default; Parallel mode is no longer supported.
- Widgets and Live Activities: improved outdated-reading indication, including a fix for premature strikethrough on Dexcom readings.
- Bug fixes and improvements for the Libre 3 Bluetooth connection.

## Supported sensors and data sources

| Sensor | Data source |
|---|---|
| FreeStyle Libre 3 / Libre 3+ | Direct Bluetooth to iPhone, or to Apple Watch during workouts, or LibreLinkUp |
| FreeStyle Libre 2 | LibreLinkUp |
| Dexcom G6 / G7 / ONE+ | Dexcom Share |

For the best direct-to-watch connection, wear your watch on the arm closest to the sensor. Connection drops can still occur and interrupt readings.

## Features

### Glucose monitoring
- Blood glucose graph on iPhone and Apple Watch
- Interactive chart on iPhone: tap to inspect individual readings
- Optional calibration offset for directly connected Libre 3 and Libre 3+ sensors
- Check your current glucose and trend using Shortcuts or Siri
- Optional always-on display mode for quick viewing

### Alerts
- Configurable low and high-glucose alerts on iPhone, Apple Watch and CarPlay
- Additional critical-low and signal-loss alerts for directly connected Libre 3 and Libre 3+ sensors
- Libre 3 and Libre 3+ warm-up status, remaining sensor life, and expiry and replacement notifications
- Optional critical delivery and individual Do Not Disturb times

### Insulin tracking
- Record insulin doses on iPhone, or with Shortcuts and Siri on iPhone and Apple Watch
- Basal injections are logged separately and do not affect IOB
- Basic carbohydrate and insulin calculator using portion size and a configurable insulin-to-carbohydrate ratio
- Insulin on board (IOB) calculation for rapid-acting and fast-rapid-acting bolus insulins
- Insulin on board and insulin activity graphs

### Widgets, Live Activities and CarPlay
- iOS Home Screen widgets, with and without graphs, in small, medium and large sizes
- Change since the previous reading, insulin on board and time since the last reading
- Time in range, minimum, average and maximum, and the last dose in the large widget
- Quick access from the widgets to the insulin entry screen
- Lock Screen widgets and StandBy widgets for a bedside view
- Live Activities for quick glucose updates, including a large-numbers layout
- CarPlay view showing current glucose and IOB
- Glucose graphs in CarPlay through widgets and Live Activities

### Apple Watch
- Native watchOS app with the glucose graph on the watch
- Workout mode with glucose monitoring and configurable low-glucose alerts for all supported providers
- Direct-to-watch Bluetooth readings from Libre 3 and Libre 3+ during workouts
- A wide range of widgets and watch face complications
- On watchOS 11 or later, Live Activities can be mirrored to the Smart Stack

### Data sharing
- Export glucose readings and recorded insulin doses to Apple Health
- With a direct Libre 3 or Libre 3+ connection, export glucose readings and insulin doses to your own Nightscout server

## Requirements

- iPhone with iOS 18 or later
- Optional: Apple Watch with watchOS 10.5 or later (Smart Stack Live Activities need watchOS 11)

## Getting the app

Download links and step-by-step usage instructions are on [flwatch.app](https://flwatch.app/) (see [Usage Instructions](https://flwatch.app/#usage)).

## Support and feedback

Please [open an issue](https://github.com/poml88/FLwatch/issues), [start a discussion](https://github.com/poml88/FLwatch/discussions) or email **flwatch [ a t ] cmdline [ d o t ] net**. Feedback is very welcome through the same channels. See also [SUPPORT.md](SUPPORT.md).

## Building from source

1. Clone this repository.
2. FLwatch uses the `RoundWhiteDiscKit` Swift package for the direct Libre 3 connection. The Xcode project expects it as a local package at `../../GitHub/RoundWhiteDiscKit`, relative to this repository.
3. Open `LibreWrist.xcodeproj` in Xcode 26 and set your own Team ID in `LibreWristConfig.xcconfig`.
4. Build and run the `FLwatch` scheme.

## Support the project

FLwatch is free. If it helps you, you can support its development via [Buy Me a Coffee](https://www.buymeacoffee.com/poml88) or [PayPal](https://paypal.me/lovemyhusky).

## Privacy, license and trademarks

- Privacy policy: [PRIVACY.md](PRIVACY.md)
- License: [MIT](LICENSE)
- All product names, trademarks and registered trademarks are the property of their respective owners. Their use here is for identification purposes only and does not imply affiliation with or endorsement by the trademark holders. This app is not affiliated with or endorsed by Abbott Diabetes Care Inc. or Dexcom Inc.
