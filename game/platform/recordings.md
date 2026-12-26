# Optional sheep recordings

Both banks are tracked in `assets/`. On 26 December 2026 Jay approved six rebuilt barks (`voice.bank`) for the public website and this repository, replacing the three approved the day before. They come from one microphone of the phone recording: the earlier mix of both cancelled part of each bark. 6 x 620 ms, 48 kHz mono PCM16, SHA-256 `96d8b8def6090ac9631c7d4072446cc8a211e72c0f7c25f85952fdb0bd281559`. That covers these clips only: never add the original recordings, speech or any other private audio. Without the banks the game falls back to procedural effects.

Joseph Sardin made these three recordings available under CC0 on BigSoundBank. Source pages checked on 23 December 2026. Preserve the stated clip order.

| Source | Original WAV SHA-256 | Processed mono WAV SHA-256 | PCM bytes |
|---|---|---|---:|
| [Sheep 2](https://bigsoundbank.com/sheep-2-s2344.html) | fb25dc7244c27945b2c0544d9f1a322f353f66f06ec86b039ca81909ac449b89 | 21108a5cca135809d9da4e088a5f67b551e422cb8715b46a37a73dcecc56f99b | 84450 |
| [Sheep 3](https://bigsoundbank.com/sheep-3-s2345.html) | fe87beccba1802ae7343021b8754788e498972ce88c2fa26106940257e8a59bc | 71b29f5a631064492160d22320a92096c4c73502300e680a27cafc1a67378ef3 | 84374 |
| [Sheep 9](https://bigsoundbank.com/sheep-9-s2351.html) | 7b3a7d066ffa89d14f51316e6814ec17035f536a77653fa7cb2b6d4b92cfbcb4 | 84c1110eba91b689e6812d8b70d31ee261334b649e7e71ee3afc40c9e932dff9 | 64584 |

Processing by TF-04 used a 75 Hz high-pass filter, 12 ms fades, −9 dBFS peak and 48 kHz signed little-endian mono PCM16. Concatenate the three processed WAV data chunks without headers. Expected length is 233408 bytes. Verify SHA-256 `1105e19a6b4541cd0bea6271d22d0d86cc9a22eb7fd7b3727c8b4356bc818600`. The runtime validates this independently from the dog calls. It retains natural pitch, applies distance gain and excludes consecutive repeats. Run game/platform/sheep_audio_test.gd on a private pack with -- --sheep and without the flag on a clean public export.
