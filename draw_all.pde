// Star system visualizer
// Stars exist at 3 depth layers, each layer reacting to a different frequency band:
//   Layer 1 (close)  — large, bright — driven by BASS
//   Layer 2 (mid)    — medium        — driven by MIDS
//   Layer 3 (far)    — tiny, dim     — driven by HIGHS

int NUM_CLOSE = 14;
int NUM_MID   = 38;
int NUM_FAR   = 120;

float[] closeX, closeY;
float[] midX,   midY;
float[] farX,   farY;

// Per-star random phase offsets so jitter feels organic, not lock-step
float[] closePhase, midPhase, farPhase;

boolean starsInitialised = false;


void initStars() {
  closeX = new float[NUM_CLOSE]; closeY = new float[NUM_CLOSE];
  midX   = new float[NUM_MID];   midY   = new float[NUM_MID];
  farX   = new float[NUM_FAR];   farY   = new float[NUM_FAR];
  closePhase = new float[NUM_CLOSE];
  midPhase   = new float[NUM_MID];
  farPhase   = new float[NUM_FAR];

  // Close stars — kept away from the dead-centre so the field looks open
  for (int i = 0; i < NUM_CLOSE; i++) {
    // Scatter across the full canvas but avoid a small centre circle
    do {
      closeX[i] = random(width);
      closeY[i] = random(height);
    } while (dist(closeX[i], closeY[i], width/2, height/2) < width * 0.08);
    closePhase[i] = random(TWO_PI);
  }

  for (int i = 0; i < NUM_MID; i++) {
    midX[i] = random(width);
    midY[i] = random(height);
    midPhase[i] = random(TWO_PI);
  }

  for (int i = 0; i < NUM_FAR; i++) {
    farX[i] = random(width);
    farY[i] = random(height);
    farPhase[i] = random(TWO_PI);
  }

  starsInitialised = true;
}


// Average a contiguous slice of the spectrum
float bandAvg(float[] s, int lo, int hi) {
  float total = 0;
  int count = hi - lo;
  for (int i = lo; i < hi; i++) total += s[i];
  return total / count;
}


void drawAll(float[] sum) {
  if (!starsInitialised) initStars();

  // ── Frequency extraction ──────────────────────────────────────────
  // sum[] has 256 bands ordered low → high
  float bassAmp = bandAvg(sum,  0,  20);   // sub-bass + bass
  float midAmp  = bandAvg(sum, 20,  90);   // lower-mids → presence
  float highAmp = bandAvg(sum, 90, 256);   // upper-mids + air

  // Normalise to [0,1] with tuned expected maxima
  float bassN = constrain(bassAmp / 30.0, 0, 1);
  float midN  = constrain(midAmp  /  5.0, 0, 1);
  float highN = constrain(highAmp /  1.5, 0, 1);

  // ── Background ───────────────────────────────────────────────────
  // Deep-space gradient: solid black with faint blue-purple centre bloom
  noStroke();
  fill(0);
  rect(0, 0, width, height);

  // Subtle nebula bloom that pulses gently with bass
  float bloomAlpha = 18 + bassN * 22;
  float bloomR     = width * (0.45 + bassN * 0.12);
  drawRadialGlow(width/2, height/2, bloomR, color(30, 10, 60), bloomAlpha);

  // ── FAR STARS — tiny, dim, high-freq shimmer ──────────────────────
  for (int i = 0; i < NUM_FAR; i++) {
    // Tiny random displacement on every frame — perlin noise per star
    float jitter = highN * 2.0;
    float nx = farX[i] + noise(farX[i] * 0.01, frameCount * 0.05 + farPhase[i]) * jitter * 2 - jitter;
    float ny = farY[i] + noise(farY[i] * 0.01, frameCount * 0.05 + farPhase[i] + 100) * jitter * 2 - jitter;

    // Brightness flickers with highAmp
    float bright = 90 + highN * 80;
    float r = 0.6 + highN * 0.6;

    noStroke();
    fill(bright * 0.90, bright * 0.85, bright, 200);
    ellipse(nx, ny, r * 2, r * 2);
  }

  // ── MID STARS — medium, teal-white, mid-freq shake ───────────────
  for (int i = 0; i < NUM_MID; i++) {
    // Oscillating displacement — each star has its own phase so they ripple
    float phase = frameCount * 0.12 + midPhase[i];
    float jitter = midN * 6.0;
    float nx = midX[i] + sin(phase)         * jitter;
    float ny = midY[i] + cos(phase * 1.3)   * jitter;

    float bright = 140 + midN * 100;
    float r = 1.4 + midN * 1.2;

    // Soft teal-white
    noStroke();
    fill(bright * 0.70, bright, bright * 0.95, 220);
    ellipse(nx, ny, r * 2, r * 2);

    // Small halo
    fill(100, 200, 190, 30 + midN * 40);
    ellipse(nx, ny, r * 6, r * 6);
  }

  // ── CLOSE STARS — large, bright white, bass jolt ─────────────────
  for (int i = 0; i < NUM_CLOSE; i++) {
    // Sharp snap jitter: mostly still, sudden kick on bass hit
    float phase = frameCount * 0.08 + closePhase[i];
    float jitter = bassN * 12.0;
    float nx = closeX[i] + sin(phase * 2.1) * jitter;
    float ny = closeY[i] + cos(phase * 1.7) * jitter;

    float bright = 200 + bassN * 55;
    float r = 3.0 + bassN * 4.5;

    // Bright white core
    noStroke();
    fill(bright, bright, bright, 240);
    ellipse(nx, ny, r * 2, r * 2);

    // Bass-reactive violet halo
    float haloAlpha = 25 + bassN * 80;
    fill(120, 80, 255, haloAlpha);
    ellipse(nx, ny, r * 5, r * 5);

    // Spike cross (4-point star shape) — scales with bass
    float spikeLen = r * (1.8 + bassN * 3.5);
    stroke(255, 255, 255, 60 + bassN * 120);
    strokeWeight(unit / 18.0);
    line(nx - spikeLen, ny, nx + spikeLen, ny);
    line(nx, ny - spikeLen, nx, ny + spikeLen);
    noStroke();
  }
}


// Draws a soft radial glow without any library dependencies
void drawRadialGlow(float cx, float cy, float maxR, color c, float alpha) {
  int steps = 18;
  for (int i = steps; i > 0; i--) {
    float r   = maxR * (i / float(steps));
    float a   = alpha * (1.0 - i / float(steps));
    fill(red(c), green(c), blue(c), a);
    noStroke();
    ellipse(cx, cy, r * 2, r * 2);
  }
}
