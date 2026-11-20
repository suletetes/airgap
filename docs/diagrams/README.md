# Architecture diagrams

Five generated views cover the whole system. Each is committed as both SVG and PNG. The SVGs are close to square so they read well inside a README, and every icon is inlined as a base64 data URI.

| View | Files | Shows |
|---|---|---|
| Client stack and local data | `01-client-stack.svg`, `01-client-stack.png` | User, Android device, Flutter UI, Riverpod, repository, local context store, Remote Config, hashed history, MethodChannel bridge |
| Native and cloud boundary | `02-native-cloud.svg`, `02-native-cloud.png` | Bridge, Kotlin handler, App Check, Firebase AI Logic, Gemini Nano, Gemini cloud, receipt |
| Policy routing | `03-policy-routing.svg`, `03-policy-routing.png` | Mode selector, `resolveMode`, `checkStatus`, local path, cloud path, blocked path |
| Prompt boundary and failover | `04-prompt-boundary.svg`, `04-prompt-boundary.png` | Consent sheet, private prompt, context-free prompt, both engines, cloud failover, receipt |
| Flutter layer architecture | `05-app-layers.svg`, `05-app-layers.png` | Presentation, application, domain, and data layers down to the native implementation |

The first two views in the previous set were very wide. They were split into four focused views instead of being forced into an unreadable shape. The layer view kept its original form because it already rendered close to square.

## Edge legend

| Colour and style | Meaning |
|---|---|
| Solid dark grey | Primary synchronous call |
| Dashed grey | Configuration or background read |
| Dashed red | Blocked path, error, or failover |
| Green | Privacy or security boundary |

## Icon sources

Icons come from the installed `diagrams` package and are selected from real provider classes, not stand ins. Flutter and Dart come from `programming`, Kotlin from `programming.language`, Android from `generic.os`, Firebase base, Remote Config, and ML Kit from the `firebase` provider, AI Platform from `gcp.ml`, and the user, lock, database, and generic cube nodes from `aws.general`.

The SVGs are portable. No absolute icon paths remain, so the files render on GitHub and on any machine without access to the Python install that generated them.

## Regenerate

Requirements: Python 3, the `diagrams` package, and the Graphviz `dot` binary.

```bash
pip install diagrams
python docs/diagrams/generate_diagrams.py
python docs/diagrams/check_ratio.py docs/diagrams/01-client-stack.png
```

The script adds the standard Graphviz install folder to PATH on Windows. It writes both formats and runs the portability fix on each SVG automatically. Current width to height ratios range from 1.29 to 1.48.

## Accuracy rule

These diagrams describe the code as it exists. No Firestore, Authentication, Crashlytics, Analytics, or redacted summary path is drawn, because none of those are implemented. If you change the bridge or the inference routing, edit `generate_diagrams.py` and regenerate in the same commit.
