# What Gather offers (checked 23 Dec 2026)

Gather (gather.town) is an online office where your team appears as pixel avatars and talks by walking up to each other. There are two versions: **2.0** (current, launched September 2025 (reported)) and **1.0 "Classic"** (older, still available to paying customers). This list is about 2.0 unless marked.

"Server?" means whether we would need one to build it; "Part" there means it works for one player, but others only see it with a server. "Ours" is our office today: **Yes**, **Part** or **No**.

## Movement and avatars
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Walking | WASD, arrows or double-click a spot | No | Part: tile walking |
| Go-kart | Hold Shift to move faster | No | Part: running |
| Find and return | Search people or areas, show your location, jump back to your desk | Part | No |
| Avatars and emotes | Customise your look; send reactions like wave or clap | Part | Part: character with name tag, no emotes |
| Dance, confetti, high-five | Playful actions (1.0 docs; unverified for 2.0) | Part | No |

Our jumping and floor sitting are extras; I found neither in Gather's docs.

## Talking: audio and video
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Nearby conversations | Hear and join people close to you; mic and camera start off | Yes | No |
| Lock conversation | Others must ask before joining | Yes | No |
| Audio settings | Noise reduction, echo reduction, auto-mute | No | No |
| Screen sharing | Show your screen, several at once | Yes | No |

## Chat
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Nearby and meeting chat | Text with people around you or in your meeting | Yes | Part: scripted coworker |
| Channels and messages | Public/private channels, direct and group messages, threads, file uploads | Yes | No |

## Meetings
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Scheduled meetings | Meeting rooms and a dedicated meeting view | Yes | No |
| Recording and AI notes | Video, transcript and summary, with hour limits | Yes | No |
| Coworking, music, announcements | Work side by side, play background music, broadcast a message (listed by Gather; details not checked) | Yes | No |
| Whiteboards and games | Shared drawing boards and embedded games (listed by Gather; details not checked) | Yes | No |

## Spaces and map building
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Templates and floors | Start from a layout; add floors | No | Part: one fixed map |
| Studio editor | Admins drag in rooms, desks, team areas and objects, then publish | Part | No |
| Desks | Claim and decorate your own desk | Part | No |
| Team areas | Named zones; can act like a meeting room | Part | No |
| Smart Objects | Objects driven by webhooks (messages from other tools) | Yes | No |

## Presence and status
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Status | Active, Busy or Away, with emoji and message | Part | No |
| Wave | Get a teammate's attention | Yes | No |
| Focus views | Simplified view and a small "mini mode" window | No | No |
| Smart status | Status follows your calendar; shows phone use and current app | Yes | No |

## Calendar and app integrations
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Google Calendar | Schedule meetings, get reminders (Chrome extension) | Yes | No |
| GitHub and Spotify | Show pull request activity and what people are playing | Yes | No |
| Apps | Web, desktop, installable web app, iPhone app | Part | Part: web |

## Admin and security
| Feature | What it does | Server? | Ours |
|---|---|---|---|
| Roles and guests | Admin, Member, Guest; guests need approval, passes last up to 12 hours | Yes | No |
| Insights | Weekly activity reports for admins | Yes | No |
| Single sign-on | Company login (SAML/OIDC), Custom plan only | Yes | No |
| Security | SOC 2 Type II audit, encryption, GDPR data agreement | Yes | No |

## Pricing
| Plan | What you get | Server? | Ours |
|---|---|---|---|
| Trial | 30 days free; there is no free plan | n/a | n/a |
| Essential | US$12 per member per month, billed yearly (monthly is probably about $15; inferred, not verified for 2.0). Guests are not charged | n/a | n/a |
| Custom | Quote; adds SSO and larger offices | n/a | n/a |

Paid recording limits: 2 recording hours and 3 transcription hours per member (minimum 20 and 30).

## Dropped, changed or coming
The changelog entries I saw run only from 30 October to 14 December 2026, so earlier 2026 changes may be missing.

- The free plan ended on 15 September 2025.
- 2.0 charges per member, not per concurrent user.
- The old Mapmaker became Studio. Custom objects and logos are not supported yet (in progress).
- Events and classrooms are offered on paid 1.0; I found no end date. I could not confirm 2.0 equivalents.
- Ghost mode, teleport, follow and "press X to interact" appear in 1.0-era guides, not in the 2.0 pages I read. Unverified, not confirmed removed.
- Planned or in progress: Android app, Outlook, pets (returning), chat exports, an AI-tool connector (MCP).

## Suggested next stages
1. **Richer single-player SDK (no server):** named areas, usable objects, emotes, status and an editable map file. Test it in the Next.js app.
2. **Multiplayer (realtime server):** shared positions, name tags, status and real chat.
3. **Proximity audio/video:** plus lockable private rooms. Needs signalling and probably a media server, building on stages 1 and 2.

Calendar, recording, AI notes and SSO can follow.

## Sources
- https://www.gather.town/
- https://www.gather.town/features
- https://www.gather.town/pricing
- https://www.gather.town/whats-new
- https://www.gather.town/roadmap
- https://www.gather.town/migration-guide
- https://www.gather.town/security
- https://support.help.gather.town/articles/1982412443-getting-started-guide
- https://support.help.gather.town/articles/6603964827-keyboard-shortcuts
- https://support.help.gather.town/articles/1963307749-studio-overview
- https://support.help.gather.town/articles/7105169617-audio-settings
- https://support.help.gather.town/articles/4822083973-meeting-recording-notes
- https://support.help.gather.town/articles/4769581716-managing-guests
- https://support.help.gather.town/articles/5381966259-sso
- https://support.help.gather.town/collections/7097648399-features
- https://support.help.gather.town/collections/1173789882-integrations
- https://support.gather.town/articles/7568409588-fun-interactions-dance-high-five-and-throw-confetti
- https://support.gather.town/hc/en-us/articles/39590892978196-Understanding-Gather-s-pricing-changes-2025
