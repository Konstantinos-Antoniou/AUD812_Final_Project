(
// ======================================================
// AUD812 2025 – Τελική Σύνθεση SuperCollider
// Konstantinos Antoniou -- ΤΧ2019081
// ======================================================

// Disable audio input (δεν το χρησιμοποιούμε)
s.options.numInputBusChannels = 0;

s.waitForBoot({
	// latency
	s.latency = 0.05;

	// --- BUSES / MASTER GRAPH ---------------------------------
	~fxBus = Bus.audio(s, 2);       // όλα τα όργανα γράφουν εδώ (pre-FX)
	~masterBus = Bus.audio(s, 2);   // FX -> master bus -> audio out

	SynthDef(\masterOut, { |inBus=0, out=0|
		var sig = In.ar(inBus, 2);
		sig = LeakDC.ar(sig);
		sig = Limiter.ar(sig, 0.99);
		Out.ar(out, sig);
	}).add;

	SynthDef(\reverbFX, { |inBus=0, out=0, mix=0.25, room=0.8, damp=0.5|
		var in = In.ar(inBus, 2);
		var wet = FreeVerb2.ar(in[0], in[1], mix, room, damp);
		Out.ar(out, wet);
	}).add;

	// --- INSTRUMENTS -------------------------------------------
	// Pad
	SynthDef(\granPad, { |out=0, freq=220, atk=2, sus=4, rel=3, amp=0.15, detune=1.01, bw=0.2|
		var env = EnvGen.kr(Env.asr(atk, 1, rel), gate: 1, doneAction: 2) * amp;
		var src = Mix([ PinkNoise.ar(0.2), LFSaw.ar([freq, freq*detune], 0, 0.2) ]);
		var cutoff = VarLag.kr(freq*4, 0.2).clip(200, 8000);
		var sig = RLPF.ar(src, cutoff, bw);
		sig = Splay.ar(sig, 0.5) * env;
		Out.ar(out, sig);
	}).add;

	// Perc
	SynthDef(\fmPerc, { |out=0, freq=200, amp=0.2, atk=0.001, dec=0.18, rel=0.35, ratio=1.5, index=2.0, pan=0|
		var env = Env.perc(atk, dec, 1, curve: -4).kr(doneAction: 2);
		var mod = SinOsc.ar(freq * ratio, 0, freq * index * env);
		var car = SinOsc.ar(freq + mod);
		var sig = car * env * amp;
		sig = HPF.ar(sig, 100);
		sig = Pan2.ar(sig, pan);
		Out.ar(out, sig);
	}).add;

	// --- START FX / MASTER -------------------------------------
	s.sync;
	~fx = Synth.tail(s, \reverbFX, [\inBus, ~fxBus, \out, ~masterBus, \mix, 0.25, \room, 0.86, \damp, 0.5]);
	~master = Synth.tail(s, \masterOut, [\inBus, ~masterBus, \out, 0]);

	// --- CLOCK / SCALE -----------------------------------------
	~t = TempoClock(76/60);         // tempo
	~scale = Scale.minor;           // A minor
	~root = 0;                      // root degree

	// --- PATTERNS ----------------------------------------------
	// Pad
	~pPad = Pbind(
		\instrument, \granPad,
		\scale, ~scale,
		\root, ~root,
		\degree, Pseq([0, 2, 4, 5, 7], inf), // A, C, E, F, G
		\octave, 4,
		\dur, Pseq([2, 2, 4, 2, 4], inf),
		\atk, 2, \rel, 3.5,
		\amp, 0.12,
		\out, ~fxBus
	);

	// Perc (κουρδισμένα στην ίδια κλίμακα)
	~pPerc = Pbind(
		\instrument, \fmPerc,
		\scale, ~scale,
		\root, ~root,
		\degree, Prand([0, 2, 4, 5, 7], inf),
		\octave, 5,
		\dur, Prand([0.25, 0.5, 0.75], inf),
		\ratio, Prand([1.5, 2], inf),
		\index, Pwhite(1.2, 2.0),
		\pan, Pwhite(-0.6, 0.6),
		\amp, 0.14,
		\out, ~fxBus
	);

	// Bass
	~pBass = Pbind(
		\instrument, \fmPerc,
		\scale, ~scale,
		\root, ~root,
		\degree, Pseq([0, 4, 5, 7], inf),  // A, E, F, G
		\octave, 2,
		\dur, Pseq([2, 2, 4, 2], inf),
		\ratio, 1, \index, 1.3,
		\pan, 0,
		\amp, 0.20,
		\out, ~fxBus
	);

	// --- PLAYERS ------------------------------------------------
	~padPlayer  = ~pPad.play(~t);
	~percPlayer = ~pPerc.play(~t);
	~bassPlayer = ~pBass.play(~t);

	// s.volume.gui; // αν θέλεις volume control GUI
});
)

// Command + .  to stop everything from playing

