# Circuit Trainer – rep counting with your headphones

A circuit-training app that counts your **push-ups, squats and jump-rope jumps automatically** from the motion sensors in your headphones. No phone in your hand and no tapping: put in your AirPods Pro, start a circuit, and the app counts your reps, moves to the next exercise and runs the rest timer.

Built on top of the open-source [OpenEarable app](https://github.com/OpenEarable/app) (Flutter) as part of a university project at KIT.

## What I built

**Circuit Trainer** (`open_wearable/lib/apps/circuit_trainer/`)
- **Rep detection** for three exercises, each with its own detector working on head-motion data (gravity and user acceleration):
  - **Push-ups:** tracks the tilt angle against a calibrated start pose and counts a down–up cycle within time limits
  - **Squats:** low-pass filtered vertical acceleration with a small descend/ascend state machine and auto-calibration
  - **Jump rope:** peak detection with a dynamic threshold that adapts to your jumping intensity
- **Circuit setup:** choose exercises, target reps per exercise and number of sets
- **Training flow:** countdown, live rep counter, automatic switch to the next exercise and a rest-timer ring
- **Goals, history and dashboard:** workout goals with progress, saved workout history and an overview of your stats (stored locally on the device)

**AirPods Pro as a wearable** (`open_wearable/lib/models/airpods_*.dart`)
- Adapter that makes AirPods Pro appear in the app like any other wearable, exposing acceleration, gravity, rotation rate, attitude and heading as sensors
- Posture tracking with AirPods

**Improvements to the existing apps**
- Heart Tracker and Posture Tracker: UI and filter improvements

## How the rep detection works

```
AirPods Pro motion data ──► exercise detector ──► rep counted?
 (gravity, acceleration)     (push-up / squat /      │
                              jump rope)              ▼
                                         counter +1 → target reached?
                                                      │
                                                      ▼
                                         next exercise / rest timer
```

Each detector ignores the first, unstable samples of a phase, smooths the signal and uses cooldowns and minimum/maximum cycle times so that shaking your head does not count as a rep.

## Tech

Flutter / Dart · [flutter_airpods](https://pub.dev/packages/flutter_airpods) for headphone motion · [fl_chart](https://pub.dev/packages/fl_chart) for charts · shared_preferences for local storage

## Run it

You need Flutter, an iPhone and AirPods Pro (headphone motion is only available on iOS).

```bash
git clone https://github.com/Radin-Hosseini/openearable-circuit-trainer.git
cd openearable-circuit-trainer/open_wearable
flutter pub get
flutter run
```

To run it on your own iPhone, set your own Apple development team in Xcode (`ios/Runner.xcworkspace`).

## Credits & license

Based on the [OpenEarable app](https://github.com/OpenEarable/app) by the OpenEarable team (MIT License). This repository is licensed under the same MIT License, see [LICENSE](LICENSE).
