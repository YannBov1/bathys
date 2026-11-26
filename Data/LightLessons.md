# Caustics, coloured rays and mixed-gas lesson updates

These are independent teaching experiments. They do not change the dive scenario, gases, simulation, history or map. All controls work through the scene or existing visual instruments, with English/French text and narrow layouts. Linked views start enabled; full explanations, equations, assumptions and references stay under the information icon.

## Water caustics

The new Physics lesson pairs a side projection of refracted sunlight with a plan view of irradiance on a flat bed. Drag the external ripple grip vertically to change amplitude (0–0.1 m) and horizontally to change wavelength (1–3 m). Move the sun to vary the incident angle (±35°); move the receiving bed to change depth (0.5–4 m). Icon controls pause/resume the moving pattern or compare a flat surface with ripples. Keyboard R/S/D selects ripple/sun/bed; arrows adjust the selection. Touch handles capture their drag while the rest of the lesson remains scrollable.

The prescribed surface is a sum of three waves:

h(x,z) = A[sin(kx − φ) + 0.6 sin(0.73kz + 0.7φ) + 0.2 sin(1.7kx + 0.9kz − 0.9φ)]

k = 2π / wavelength

Analytic derivatives give the local normal. Equal-power parallel rays start on a horizontal plane in air; a contractive fixed-point iteration intersects the height field. Snell refraction uses n_air = 1 and n_water = 1.333. Each transmitted ray reaches y = −depth. The side scene projects rays launched along a strip; their out-of-plane directions are retained for the full floor calculation.

The plan view bins 128 × 128 launch rays across a 10 × 10 m source region into a 72 × 72 receiving image spanning 4 × 4 m. The launch window is centred to keep the receiving region covered as the sun tilts. Bilinear deposition weights each ray by launch-cell area / receiving-pixel area. Two fixed small smoothing passes regularize finite sampling and ideal geometric singularities. Display brightness is compressed as 1 − exp(−0.45 I); it is not an absolute photometric measurement. A flat surface uses its analytic uniform result instead of showing sampling noise as false caustics. Image refreshes are limited to roughly 5.5 per second; vertical incidence avoids unnecessary surface-intersection iterations.

This is a geometrical optics illustration, without Fresnel loss, absorption, scattering, finite-sun blur, diffraction or a hydrodynamic wave solver. It demonstrates redistribution and focusing, not creation of light. Sources: [OpenStax: Snell refraction](https://openstax.org/books/university-physics-volume-3/pages/1-3-refraction), [Stanford’s pond-bed caustics project](https://graphics.stanford.edu/~renng/class/cs348b/). The implementation is a small forward ray-density model, not the project’s full photon mapper.

## Underwater colour: visible light paths

Six fish-colour swatches select the existing synthetic white, red, yellow, green, blue or near-black reflectance spectra. The original multi-material image preview remains available. The scene now draws animated surface-to-target, torch-to-target and target-to-eye paths. Absorption is indicated by fading light and terminating cross markers; scattering produces direction-changing branches and pale veiling-light paths towards the eye. These are schematic cues, not Monte Carlo photon histories or calibrated particle counts. Scattering redirects light; refraction at a curved surface produces the focusing seen in the caustics lesson.

`BathysUnderwaterOptics.scene_rays` integrates the same 61 wavelength samples, D65 source, Jerlov water spectra, CIE observer and linear-sRGB transform as the existing image model. The reflected path includes the chosen fish reflectance and illumination at the target, then exp[−(a+b)r] along its remaining path. Its endpoint therefore agrees with the direct image-model signal for that material. The incoming daylight samples use Kd with depth; the torch beam includes its strength, attenuation and geometric fall-off. Zero torch power produces no visible torch beam. Fixed display exposure preserves colour loss and darkness instead of normalizing each ray to full brightness. The fish outline remains identifiable when its actual signal is dark.

Branch geometry follows the forward-bias control qualitatively; it is not an HG direction sampler. Backscatter remains independent of fish reflectance. The existing [optical data provenance](Optics/PROVENANCE.md), image-model assumptions and sources remain unchanged. The swatches use bounded grid rows and the lesson scroll reserves its scrollbar gutter to avoid unstable preview sizing while switching topics on phones.

## Bühlmann: O₂ / N₂ / He composition

The shared segmented mixture instrument now appears in both loading and ascent stages. Oxygen and helium dividers set their fractions; nitrogen fills the remainder, keeping the total at 100%. Air stays the default. The selected mixture applies throughout exposure and the preview wait; no implicit gas switch is added.

Every experiment still starts with **surface-air equilibrium at 1 bar**: P₀,N₂ = (1 − 0.0627) × 0.79 bar and P₀,He = 0. Selecting trimix does not silently pre-saturate the tissues with helium. Each gas advances with its own existing `BathysTissue` half-times:

Pgas(t) = PI,gas + (P₀,gas − PI,gas) exp(−ln(2) t / t½,gas)

PI,gas = (Pambient − 0.0627 bar) × fraction_gas

The scene stacks nitrogen in aqua and helium in violet. Curve markers, total inert-gas pressure, M-values, GF limits, ceilings and controller selection include both gases. The loading curve sums the two exponentials; there is no single half-time marker for a mixed-gas total. Oxygen is not treated as inert gas. The information readout labels the nitrogen-gap percentage explicitly, rather than implying that two gases share one half-time.

Mixed a/b coefficients reuse the planner’s pressure-weighted rule, for example a = (aN PN + aHe PHe)/(PN + PHe), similarly for b. The initial GF Low ceiling rounded up to 3 m remains the frozen illustration anchor; the existing interpolation to GF High stays intact. Profile scrubbing/playback recomputes both tissue gases. Changing composition redefines the experiment and stops its animation, just like changing exposure parameters. This does not add a real dive schedule, oxygen-exposure calculation or mixture-suitability assessment. [Shearwater’s technical manual](https://www.shearwater.com/wp-content/uploads/2022/05/Petrel-3_Technical_Manual_RevB.pdf) remains the lesson’s GF/model reference.

## Verification

`Tests/LightAndMix.gd` covers Snell refraction, ray normalization/bed intersection, uniform flat illumination, wave concentration and mean power, spectral agreement with the image model, fish-dependent colour, zero-power torch, analytic nitrogen/helium exchange, initial nitrogen washout on oxygen, scene/touch/keyboard manipulation, mixture-divider normalization, profile scrubbing, mixed ceilings, French phone widths and unchanged scenario/history. Native captures show flat/rippled water, different fish rays, trimix loading/ascent and narrow layouts. Existing optics, Bühlmann, profile, lesson, navigation and numerical reference suites provide regression checks.
