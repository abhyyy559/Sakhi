# Sakhi motion skills pack

Folders go into `.claude/skills/` (Claude Code), or zip one skill folder and upload it in Settings, Capabilities, Skills.

## 1-in-app-motion (use now)
| Skill | Source (MIT) | Why it is here |
|---|---|---|
| motion-design | LottieFiles/motion-design-skill | Timing, easing, choreography, 8-step checklist, motion personalities. The core rulebook. |
| animate | emilkowalski/skills | Decides if, why and how a thing should animate, in the right order. |
| choreograph | emilkowalski/skills | Order and overlap when several things move together (our onboarding steps). |
| review-animations | emilkowalski/skills | Critique pass on any motion before it ships. |
| apple-design | emilkowalski/skills | Apple-style fluid, physical motion. Matches your Apple reference. |
| animation-vocabulary | emilkowalski/skills | Turns "the bouncy thing" into the exact term, so you can prompt precisely. |
| gestures | emilkowalski/skills | Drag, swipe and sheet motion that follows the finger. |

## 2-launch-videos (later, for the launch film)
hyperframes, hyperframes-registry, style-sampling (heygen-com/hyperframes). Matches the HyperFrames stack you already use. Registry blocks are not bundled (100 MB+); install them with the CLI when you start.

## Left out on purpose
- gsap-skills: web only. Add it when the marketing site starts.
- remotion skills: you already use HyperFrames.
- media-use: calls paid external APIs with your keys.
- design-motion-principles: overlaps review-animations.

## Safety
Third-party instructions. I scanned for download-and-run commands, eval, key harvesting and prompt-injection phrases and found none, but read a skill before installing it.
