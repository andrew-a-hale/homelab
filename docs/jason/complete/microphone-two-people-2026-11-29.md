# Jason: a microphone for a shared, loud room — 2026-11-29

## Ask

"Microphone solution for the two-person room." One mic that picks up me and
not the other people, who may be talking — or shouting — in the same room.
The real scenario turned out to be narrower and harder than the TODO said:
**I am on a Discord call while gaming.** So the mic has to coexist with game
audio on the same head.

**Decision: buy a Geekria boom-mic replacement cable for the HD 599 (~$45).**
Everything else is rejected below with the number or constraint that killed it.

## What was measured (2026-11-28, on `jason`, with the Blue Yeti)

Yeti `b58e:9e84`, card 0, cardioid, `s16le 2ch 48000Hz`, two people in the
room. The Yeti cannot be turned to point away from the second talker — the desk
layout does not allow it, so the cardioid's rear null is never aimed at them.

| source | level |
|---|---|
| me, "very close" | ≈ −45 dBFS |
| other person, 1 m away | ≈ −50 dBFS |
| room floor (silence) | −36.9 dBFS at session start, −47.7 dBFS after the digital trim fix |

**5 dB of separation.** That is the finding. It corresponds to a 1.8× distance
ratio, i.e. the capsule sat ~55 cm from my mouth, not the 10 cm it felt like.

Gain cannot change the ratio: the Yeti has the analog dial and a USB
`Mic Capture Volume` (ALSA `numid=8`, −8…+14 dB, found at **+9 dB**) in series,
and both scale me and them equally. Pulling the digital trim down dropped the
floor 11 dB (−36.9 → −47.7) and is the one change left in place.

## Why no software fix exists at 5 dB (tried 2026-11-28, reverted)

`noise-suppression-for-voice` + an LSP gate in a
`libpipewire-module-filter-chain` graph: Yeti → RNNoise (VAD 90%) → gate
(−24 dBFS, 100 ms hold, −70 dB reduction) → virtual source "Yeti Clean". It
worked exactly as designed (gate shut = −90.3 dBFS digital silence) and was
useless:

- **A gate keys on level.** With 5 dB of separation there is no threshold that
  admits one talker and rejects the other; every candidate value chops my own
  quiet syllables.
- **RNNoise is trained on noise, not on talkers.** A second voice is the
  interference here.
- **Beamforming needs an array.** One capsule. Four patterns is the whole menu.

## The constraint chain that decided it (2026-11-29)

### A shout beats a boom by 10 dB

A shout is ~100 dB SPL at 1 m; conversational speech ~60. That is **+40 dB**.
A boom at 3 cm gives 20·log(100/3) ≈ **30 dB** of distance advantage. Net: a
yelling person is still ~10 dB above me at my own cheek. Distance loses to
volume, so "put the mic closer" alone is not a solution — the close-talk mic is
the *signal path*, and push-to-talk is what actually delivers isolation.

### Directionality cannot be bought

| mechanism | physics | reality at speech frequencies |
|---|---|---|
| cardioid / supercardioid capsule | pressure gradient | −6 / −8.6 dB at 90°, ~−20 dB rear |
| shotgun (interference tube) | tube length ~ wavelength | 10–20 dB above ~1 kHz, **≈0 dB below 300 Hz** — where a shout's energy is |
| beamforming array | beamwidth ≈ λ/D | 1 kHz λ = 34 cm; 4 mics = 6 dB in a diffuse field |
| parabolic reflector | gain ≈ (D/λ)² | needs 30 cm+, only above ~1 kHz |

No mic that fits on a head or a desk gives 25–30 dB of broadband rejection.

### The WH-1000XM6 cannot be in this path

The XM6 is the one device that *does* solve this in the room — six-microphone
AI beamforming array (12 mics total across ANC and voice) — and it was the
first candidate, since it is already here for work. It is ruled out by three
facts, in order:

1. **USB-C is charging only.** No USB audio class on any 1000X model. The only
   audio paths are Bluetooth and the 3.5 mm cable.
2. **The 3.5 mm cable kills Bluetooth**, so it carries no mic.
3. **Therefore the mic only exists over Bluetooth, and a live mic forces the
   HFP profile: mono, 16 kHz, both directions.** BlueZ will not run A2DP and
   HFP simultaneously on one device.

So an XM6 doing the call puts *all* audio on that link — including game audio —
at phone quality. For **call-only** the XM6 is still excellent and worth
pairing to Jason; for **call-while-gaming** it cannot be the device. One head,
one link.

Note for later, if the XM6 is ever wired up: Jason has `hci0` present and
`btusb` bound (MediaTek `0e8d:0616`) but **`bluez` is not installed** — only
`bluez-libs`, and `bluetooth.service` is `not-found`. Needs
`pacman -S bluez bluez-utils` first.

### The HD 599 is a gift and a problem

Current headphones are **Sennheiser HD 599**: open-back, over-ear, 50 Ω, wired.

- **Open-back rules out every stacking trick.** The XM6 cannot sit over them,
  and IEMs-under-the-XM6 needs IEMs I do not own. Also, the open grille leaks
  *outward*, so a cup-mounted boom sits ~2 cm from the escaping game audio and
  will transmit some of my own game sound.
- **It has a detachable 2.5 mm cable into the left cup.** That is the opening:
  a mic can ride the existing connector instead of being glued to a curved
  open-back grille.

## Decision

**Geekria boom-mic replacement cable for HD 620S/599/598/505** — 2.5 mm plug
into the cup, boom capsule out front, inline volume and **mute**. ~AUD $45
(unverified — check at purchase; the Amazon listing is `B09C5TM8SP`).

Why this and not a ModMic:

- No adhesive base on a rounded mesh cup. The ModMic's magnetic disc needs a
  flat spot; the HD 599's outer cup is a curved oval grille in a plastic frame.
  It can be done, badly.
- The inline mute is push-to-talk as hardware — which, per the +40 dB maths
  above, is the part that actually does the isolating.
- $45 vs $99–129 for a capsule that would fight the mount.

**Be honest about the capsule:** single omni electret, no cardioid, no DSP. So
the whole load falls on distance (4 cm vs 1 m = 28 dB) against a shout's +40 dB
— a 12 dB deficit with no pattern rejection. It works because of the mute
button and discipline, not because of the mic.

## Rejected

| option | why not |
|---|---|
| Keep the Yeti + any filter/gate | measured 5 dB; a gate cannot split two talkers, RNNoise does not remove voices. Tested, reverted. |
| ModMic USB 2 ($99–129) | single cardioid capsule, 3 cm, no DSP — same class as the Yeti, just closer, and it needs to be glued to the HD 599's curved grille. |
| Lavalier / clip-on | almost all are omnidirectional (Rode Lavalier GO, smartLav+, DJI Mic), so zero pattern rejection; and a shirt clip does not track the head, so 20 cm becomes 40 cm the moment I lean back, plus rustle. |
| Supercardioid / hypercardioid condenser | −8.6 / −12 dB at 90° vs cardioid's −6 dB. Real, and nowhere near enough to close a 40 dB shout gap. |
| Shotgun | needs length, and gives nothing below 300 Hz where the shout lives. |
| Beamforming USB array (ReSpeaker, miniDSP UMA-8) | 6–10 dB on a 1 m talker; the beam is formed for me and a talker 1 m away is only just off-axis. |
| Acoustic screen between us | 3–8 dB, >500 Hz. Helps the room, not the voice. |
| Dynamic mic (SM58 + interface, MV7+, Q2U) | low sensitivity is linear — it scales both talkers equally, exactly like the Yeti's two gain stages. Buys headroom against clipping, not rejection. |
| WH-1000XM6 for call-while-gaming | charge-only USB-C → mic only over Bluetooth → HFP mono 16 kHz for everything, game audio included. Keep it for call-only. |
| Throat mic / contact mic | genuinely the only air-independent pickup (it does not listen to the room at all). Not rejected on physics — rejected on cost/comfort/intelligibility until the $45 cable proves insufficient. Revisit if it does. |
| Two-capsule differential boom (DIY) | near-common-mode rejection of a 1 m talker with 1 cm capsule spacing; 10–15 dB. Also the fallback, not the first move — it needs capsule matching and a null trim, and the HD 599's detachable connector is a clean place to feed it later. |
| Nvidia Broadcast / Krisp on the 3070 | 10–15 dB and it eats my own quiet syllables. Free, so still worth a test if the cable disappoints. |
| Push-to-talk | not a mic, but $0 and the correct answer to "only pick up my voice". Now hardware, via the cable's mute. |

## Still unmeasured

- **The actual shout level in this room.** The +40 dB figure is a textbook
  number, not a measurement here. Until it is measured, "PTT is enough" is an
  assumption.
- **Whether the Geekria capsule is loud enough** that game audio leaking
  through the open grille is not louder at the boom than my voice. Five minutes
  once it is plugged in.
- **The Sennheiser 2.5 mm pinout.** The known failure mode on these cables. Buy
  somewhere with returns and check before relying on it.

## Preserved operational note: never restart `pipewire-pulse` while Steam runs

Doing it killed WoW's audio mid-game: `pipewire-pulse` recreates
`/run/user/1000/pulse/native` with a new inode, but pressure-vessel keeps the
**old** socket bind-mounted at `/run/pressure-vessel/pulse/native`
(`PULSE_SERVER`) for the lifetime of the Steam session. `winepulse` then gets
`Connection refused`, the in-game device list is empty, and restarting only the
game does not help — the whole Steam session has to be restarted so the bind is
rebuilt.

Diagnosis: compare inodes and dates —

```bash
stat -c '%i %y %n' /proc/<Wow.exe pid>/root/run/pressure-vessel/pulse/native \
                   /run/user/1000/pulse/native
```

Different inodes and dates means this is the problem. Changing the *default*
sink/source with `pactl set-default-*` is safe; it is the restart that breaks it.

## What was changed on Jason and reverted (2026-11-28)

Installed `noise-suppression-for-voice`, `lsp-plugins-ladspa`, `ladspa`;
`~/.config/pipewire/pipewire.conf.d/60-mic-clean.conf`; `~/.local/bin/mic-gate`.
All removed and pipewire restarted. The `Mic Capture Volume` digital trim now
sits at its lowest instead of the original +9 dB — 11 dB quieter, the back dial
compensates, nothing else on the machine changed. The Yeti is still the default
source.
