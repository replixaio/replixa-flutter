# replixa_flutter

<p align="center">
  <img src="https://raw.githubusercontent.com/replixaio/replixa-flutter/main/docs/banner.webp" width="100%" alt="Replixa for Flutter: one inbox for every conversation">
</p>

[Replixa](https://replixa.io) in-app customer chat for Flutter.

This is a thin wrapper: the chat screens are the native Replixa SDKs for
[iOS](https://github.com/replixaio/replixa-ios-sdk) and
[Android](https://github.com/replixaio/replixa-android-sdk). Colours, texts and
team photos come from your widget settings in the Replixa dashboard.

<p align="center">
  <img src="https://raw.githubusercontent.com/replixaio/replixa-flutter/main/docs/demo.webp" width="320" alt="Replixa chat: welcome, typing, conversation and attachments">
</p>

## Requirements

| | Minimum |
| --- | --- |
| Flutter | 3.44 |
| iOS | 16.0, built with Xcode 26 or later |
| Android | `minSdk` 24, `compileSdk` 37.2, Kotlin 2.4 (2.5.0 recommended), JDK 17 |

You also need a Replixa workspace, its widget key (`wk_...`), and your bundle ID
and application ID in the workspace's list of mobile apps.

## Install

Not yet published on pub.dev.

```sh
flutter pub add replixa_flutter
```

### iOS setup

Set the app target's **iOS Deployment Target** to 16.0. With Swift Package
Manager (the Flutter default) there is nothing else to do.

If your app turned Swift Package Manager off, set `platform :ios, '16.0'` in
`ios/Podfile` and add the native SDK there, because it is not on the CocoaPods
trunk:

```ruby
pod 'Replixa', :podspec => 'https://raw.githubusercontent.com/replixaio/replixa-ios-sdk/1.0.1/Replixa.podspec'
```

### Android setup

In `android/settings.gradle.kts`, set Kotlin to 2.5.0 and add the Compose
compiler plugin with the same version:

```kotlin
plugins {
    // ...
    id("org.jetbrains.kotlin.android") version "2.5.0" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.5.0" apply false
}
```

In `android/app/build.gradle.kts`, compile against API 37.2:

```kotlin
android {
    compileSdk {
        version = release(37) {
            minorApiLevel = 2
        }
    }
}
```

Install the platform `platforms;android-37.2` with the SDK Manager.

## Widget key and app IDs

The SDK needs your widget key, and your workspace must allow your app.

### 1. Get your widget key

1. Sign in to the [Replixa dashboard](https://dashboard.replixa.io).
2. Open **Settings › Website**, then **Install guide**.
3. Copy the value after **Your widget key**. It starts with `wk_`.

The key is public: it is safe to ship in your app. It is the same key that your
website's install code uses.

### 2. Register your app

1. Open **Settings › Website › Mobile apps** and select **Add app**.
2. For iOS, choose **iOS** and enter the **Bundle ID** (Xcode: target › General › Identity).
3. For Android, choose **Android** and enter the **Application ID** (`applicationId` in `android/app/build.gradle.kts`).
4. Select **Save changes**.

Add one entry per platform: the two IDs can differ. An app that is not listed
cannot connect.

### 3. Use the key

Pass it to `configure` once, when your app starts:

```dart
await Replixa.configure('wk_xxxxxxxxxxxxxxxx');
```

To keep it out of the source code, pass it when you run or build:

```sh
flutter run --dart-define=REPLIXA_WEBSITE_ID=wk_xxxxxxxxxxxxxxxx
```

```dart
await Replixa.configure(const String.fromEnvironment('REPLIXA_WEBSITE_ID'));
```

## Usage

```dart
import 'package:replixa_flutter/replixa_flutter.dart';

// Once, when your app starts (after WidgetsFlutterBinding.ensureInitialized()).
// Listeners go first: events are not replayed.
final events = Replixa.events.listen((event) {
  if (event is ReplixaMessageReceived) {
    print('${event.message.senderName}: ${event.message.text}');
  }
});
await Replixa.configure(
  'YOUR_WIDGET_KEY',
  const ReplixaOptions(colorScheme: ReplixaColorScheme.system),
);

// From your own button. The SDK draws no floating button.
await Replixa.openChat(presentation: ReplixaPresentation.sheet);

// Unread badge.
final unread = Replixa.unreadCount.listen(setBadge);
```

### Identifying users

The signature must be computed **on your server**. Never put the workspace's
identity secret in the app.

```js
// Server (Node.js)
import { createHmac } from 'node:crypto';

function replixaSignature(secret, userId, email) {
  const signatureTs = Math.floor(Date.now() / 1000);
  const payload = `v1\n${userId ?? ''}\n${email.trim().toLowerCase()}\n${signatureTs}`;
  const signature = createHmac('sha256', secret).update(payload).digest('hex');
  return { signature, signatureTs };
}
```

```dart
final result = await Replixa.identify(ReplixaUser(
  userId: user.id,
  email: user.email,
  name: user.name,
  signature: user.replixaSignature,
  signatureTs: user.replixaSignedAt, // seconds, not milliseconds
));

// On sign out
await Replixa.reset();
```

## API

| Member of `Replixa` | Description |
| --- | --- |
| `configure(websiteId, [options])` | Call once before anything else. |
| `openChat(presentation:, textDirection:)` | `fullScreen` (default), `sheet` or `push`. Does nothing if the chat is open. |
| `closeChat()` | Closes the chat, however it was opened. |
| `identify(user)` | Returns `verified` and, on iOS only, `ignoredFields`. |
| `setCustomData(data)` | Strings, numbers and booleans, merged with earlier calls. |
| `reset()` | Forgets the visitor. Call on sign out. |
| `getUnreadCount()` | Messages that arrived while the chat was not on screen. |
| `unreadCount` | Stream: the current count, then changes. |
| `events` | Stream of `ReplixaEvent`. |

Errors are thrown as `ReplixaException`, with a `code`.

The chat is presented natively, above your Flutter UI. It is not a `Navigator`
route: use `closeChat()` to close it from code. `push` slides from the side given
by `textDirection` (default: from the device language).

## Example

First add the example's IDs to your workspace's mobile apps (see
[Register your app](#2-register-your-app)):

| Platform | ID |
| --- | --- |
| iOS | `io.replixa.example.replixaFlutterExample` |
| Android | `io.replixa.example.replixa_flutter_example` |

Then, from the repository root:

```sh
scripts/setup-example.sh
cd example
flutter run --dart-define=REPLIXA_WEBSITE_ID=wk_...
```

## License

The wrapper is [MIT](LICENSE). The native SDKs that your build downloads are
licensed under the Replixa SDK License.
