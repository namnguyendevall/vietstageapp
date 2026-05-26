import math
import wave
import struct
import random
import os

def generate_wav(filename, samples, sample_rate=44100):
    with wave.open(filename, 'w') as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        for s in samples:
            # clip
            s = max(-1.0, min(1.0, s))
            val = int(s * 32767.0)
            wav_file.writeframesraw(struct.pack('<h', val))

def get_freq(note_idx):
    # C4 = 261.63, D4 = 293.66, E4 = 329.63, F4 = 349.23, G4 = 392.00, A4 = 440.00, B4 = 493.88, C5 = 523.25
    freqs = [261.63, 293.66, 329.63, 349.23, 392.00, 440.00, 493.88, 523.25]
    return freqs[note_idx]

def make_dan_tranh(note_idx, sample_rate=44100, duration=2.0):
    freq = get_freq(note_idx)
    samples = []
    num_samples = int(sample_rate * duration)
    for i in range(num_samples):
        t = i / sample_rate
        # Triangle + Sine for plucked string
        p = t * freq
        p -= int(p)
        triangle = 2.0 * abs(2.0 * p - 1.0) - 1.0
        sine = math.sin(2 * math.pi * freq * t)
        
        val = (triangle * 0.4 + sine * 0.6)
        
        # Exponential decay
        decay = math.exp(-t * 3.0)
        samples.append(val * decay * 0.8)
    return samples

def make_dan_bau(note_idx, sample_rate=44100, duration=2.5):
    freq = get_freq(note_idx)
    samples = []
    num_samples = int(sample_rate * duration)
    for i in range(num_samples):
        t = i / sample_rate
        # More harmonics, rich sine
        sine1 = math.sin(2 * math.pi * freq * t)
        sine2 = math.sin(2 * math.pi * freq * 2 * t) * 0.3
        sine3 = math.sin(2 * math.pi * freq * 3 * t) * 0.1
        
        val = (sine1 + sine2 + sine3)
        
        # Pluck attack then slow decay
        attack = min(1.0, t * 50.0)
        decay = math.exp(-t * 1.5)
        samples.append(val * attack * decay * 0.8)
    return samples

def make_sao_truc(note_idx, sample_rate=44100, duration=1.5):
    freq = get_freq(note_idx)
    samples = []
    num_samples = int(sample_rate * duration)
    for i in range(num_samples):
        t = i / sample_rate
        # Breath + Sine
        sine = math.sin(2 * math.pi * freq * t)
        sine2 = math.sin(2 * math.pi * freq * 2 * t) * 0.1
        noise = random.uniform(-1.0, 1.0) * 0.05
        
        val = sine + sine2 + noise
        
        # ADSR
        env = 1.0
        if t < 0.1:
            env = t / 0.1
        elif t > duration - 0.2:
            env = (duration - t) / 0.2
            
        samples.append(val * env * 0.7)
    return samples

def make_trong(note_idx, sample_rate=44100, duration=1.0):
    samples = []
    num_samples = int(sample_rate * duration)
    
    # C4 is "Tùng", G4 is "Cắc"
    if note_idx == 4: # G4 -> Cắc (Vành trống)
        for i in range(num_samples):
            t = i / sample_rate
            noise = random.uniform(-1.0, 1.0)
            sine = math.sin(2 * math.pi * 1200 * t)
            val = noise * 0.5 + sine * 0.5
            decay = math.exp(-t * 25.0)
            samples.append(val * decay * 0.8)
    else: # Tùng (Mặt trống)
        for i in range(num_samples):
            t = i / sample_rate
            # Pitch drop
            freq = 150.0 * math.exp(-t * 5.0)
            sine = math.sin(2 * math.pi * freq * t)
            noise = random.uniform(-1.0, 1.0) * 0.1
            val = sine + noise
            decay = math.exp(-t * 5.0)
            samples.append(val * decay * 0.9)
    return samples

notes = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
instruments = {
    "dan_tranh": make_dan_tranh,
    "dan_bau": make_dan_bau,
    "sao_truc": make_sao_truc,
    "trong": make_trong
}

out_dir = "d:/vietstage/godot/audio"
os.makedirs(out_dir, exist_ok=True)

for inst, func in instruments.items():
    for idx, note in enumerate(notes):
        filename = os.path.join(out_dir, f"{inst}_{note}.wav")
        samples = func(idx)
        generate_wav(filename, samples)
        print(f"Generated {filename}")
