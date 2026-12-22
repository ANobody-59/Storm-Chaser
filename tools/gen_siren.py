import numpy as np, scipy.signal as sg, scipy.io.wavfile as wf, sys
SR = 22050
T = 29.5
n = int(SR * T); t = np.arange(n) / SR
rng = np.random.default_rng(11)

# Rotor speed 0..1: slow wind-up (0-7.5 s, fast then easing in), sustain, slow coast-down.
UP, HOLD_END, STOP = 7.0, 21.0, 28.0
up = 1 - np.exp(-3.2 * np.clip(t / UP, 0, 1)); up /= up.max()
up = up * (0.5 - 0.5 * np.cos(np.pi * np.clip(t / UP, 0, 1))) ** 0.35  # gentle start
x_dn = np.clip((t - HOLD_END) / (STOP - HOLD_END), 0, 1)
down = (0.5 + 0.5 * np.cos(np.pi * x_dn)) ** 0.8  # long, slow coast-down
s = np.where(t < UP, up, np.where(t < HOLD_END, 1.0, down))
s = sg.filtfilt(*sg.butter(2, 3 / (SR / 2)), s)  # smooth joins
s = np.clip(s, 0, 1)

F_LO, F_HI = 165.0, 445.0
RATIO = 1.19  # ~minor third, dual-rotor chord
# Rotating horn: one turn every ~12 s, faces you at t=9 s and t=19 s.
ROT = 10.0
theta = 2 * np.pi * (t - 9.0) / ROT
facing = (1 + np.cos(theta)) / 2
doppler = 1 + 0.006 * np.sin(theta)  # towards -> slightly sharp, away -> flat
f_a = (F_LO + (F_HI - F_LO) * s) * doppler * (1 + 0.002 * np.sin(2 * np.pi * 0.7 * t))
f_b = f_a * RATIO

def voice(freq, amps):
    ph = 2 * np.pi * np.cumsum(freq) / SR
    out = np.zeros(n)
    for k, a in enumerate(amps, 1):
        lim = np.clip((0.42 * SR - k * freq) / (0.05 * SR), 0, 1)
        out += a * lim * np.sin(k * ph + rng.uniform(0, 6.28))
    return out

amps = [1.0, 0.30, 0.22, 0.08, 0.06, 0.025, 0.015]
dry = voice(f_a, amps) + 0.85 * voice(f_b, amps) + 0.12 * voice(f_a * 1.003, amps)
# brightness follows the horn: dull when facing away
dull = sg.filtfilt(*sg.butter(2, 700 / (SR / 2)), dry)
bright = sg.filtfilt(*sg.butter(2, 3200 / (SR / 2)), dry)
dry = dull + (bright - dull) * facing ** 1.5
gain_dir = 0.22 + 0.78 * facing ** 2
loud = np.clip(s, 0, 1) ** 1.3
dry *= gain_dir * loud
# a soft rotor "whoosh"
air = sg.filtfilt(*sg.butter(2, [300 / (SR / 2), 1800 / (SR / 2)], btype="band"), rng.standard_normal(n))
dry += 0.015 * air / np.abs(air).max() * loud * np.abs(dry).max()

def outdoor(x, wet, slaps, tail_s, lp):
    y = x.copy()
    for d_ms, g in slaps:  # slap echoes off buildings, each a little duller
        d = int(d_ms / 1000 * SR)
        e = sg.lfilter(*sg.butter(1, lp / (SR / 2)), np.concatenate([np.zeros(d), x[:-d]]))
        y += g * e
    m = int(tail_s * SR); tt = np.arange(m) / SR
    ir = rng.standard_normal(m) * np.exp(-6.9 * tt / tail_s) * np.clip(tt / 0.05, 0, 1)
    ir = sg.lfilter(*sg.butter(2, lp / (SR / 2)), ir)
    tail = sg.fftconvolve(x, ir)[:n]
    tail *= np.abs(x).max() / (np.abs(tail).max() + 1e-9)
    return y + wet * tail

def smooth(v):
    v = np.clip(v, 0, 1); return v * v * (3 - 2 * v)

def finish(path, y):
    y = y * smooth(np.minimum(t / 0.05, (T - t) / 0.4))
    y -= np.linspace(y[0], y[-1], n)  # exact zero ends
    y = y / np.abs(y).max() * 10 ** (-3 / 20)
    pcm = np.round(y * 32767).astype(np.int16)
    wf.write(path, SR, pcm)
    print(path, len(pcm) / SR, "s, peak dBFS %.2f" % (20 * np.log10(np.abs(pcm).max() / 32767)),
          "clipped", int((np.abs(pcm) >= 32767).sum()), "ends", pcm[0], pcm[-1])
    return pcm

out = sys.argv[1]
near = finish(out + "/siren_wail.wav",
              outdoor(dry, 0.35, [(170, 0.32), (260, 0.22), (390, 0.15)], 1.8, 3000))
# far: air absorption (strong high cut), more and longer reverb, less direct sound
far_dry = sg.lfilter(*sg.butter(3, 850 / (SR / 2)), dry)
far = finish(out + "/siren_wail_far.wav",
             0.7 * outdoor(far_dry, 0.9, [(210, 0.45), (330, 0.35), (480, 0.25), (650, 0.15)], 2.8, 1100))

import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
fig, ax = plt.subplots(3, 1, figsize=(11, 10))
for i, (y, nm) in enumerate([(near, "near"), (far, "far")]):
    ff, tt, S = sg.spectrogram(y.astype(float), SR, nperseg=2048, noverlap=1536)
    D = 10 * np.log10(S + 1e-9); D = np.clip(D, D.max() - 70, None)
    ax[i].pcolormesh(tt, ff, D, shading="auto"); ax[i].set_ylim(0, 3000); ax[i].set_title(nm)
w = int(0.05 * SR)
for y, nm in [(near, "near"), (far, "far")]:
    r = np.sqrt(np.convolve((y / 32767.0) ** 2, np.ones(w) / w, "same"))
    ax[2].plot(t, 20 * np.log10(r + 1e-5), label=nm)
ax[2].set_ylim(-60, 0); ax[2].legend(); ax[2].set_title("RMS envelope dB (50 ms)")
plt.tight_layout(); plt.savefig("siren_spectrogram.png", dpi=75)
