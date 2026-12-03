# Caustics, coloured rays and mixed-gas lesson updates

These are independent teaching experiments. They do not change the dive scenario, gases, simulation, history or map. All controls work through the scene or existing visual instruments, with English/French text and narrow layouts. Linked views start enabled; full explanations, equations, assumptions and references stay under the information icon.

## Water caustics

The new Physics lesson pairs a side projection of refracted sunlight with a plan view of irradiance on a flat bed. Drag the external ripple grip vertically to change amplitude (0–0.1 m) and horizontally to change wavelength (1–3 m). Move the sun to vary the incident angle (±35°); move the receiving bed to change depth (0.5–4 m). Icon controls pause/resume the moving pattern or compare a flat surface with ripples. Keyboard R/S/D selects ripple/sun/bed; arrows adjust the selection. Touch handles capture their drag while the rest of the lesson remains scrollable.

Six crossing waves at different angles, wavelengths and speeds give the surface more varied curvature. Their analytic derivatives give the local normal for Snell refraction. The side view traces a strip of rays from above the surface. The floor view projects the surface onto a 512 × 512 receiving image over 4 × 4 m. Its 208 × 208 grid in white light and 124 × 124 grid per wavelength in spectral modes keep the animated GPU workload bounded. Each triangle contributes according to the ratio of its source area to its projected area. Overlapping projections add their light, forming thin fold lines. At a slanted sun angle a projected-area factor weights the light each patch receives. A small pixel filter and compressed brightness keep the brightest lines readable on the textured bed. The projection runs on the GPU and wave animation updates at up to roughly 30 frames per second.

**White light** uses one water index, 1.333. With dispersion on, both views trace eight wavelengths from 400 to 700 nm, using indices for fresh water near 20 °C. The side view interpolates display colours between samples and magnifies one ray’s split at the bed. Violet bends slightly more towards the local normal than red. The overhead pattern adds the eight separately refracted projections. Their approximate display colours are weighted by sample spacing and normalized to sum to neutral white. **Colour fringes ×8** enlarges the index differences around 1.333 and makes the displayed fringes more saturated. The scene omits Fresnel reflection, absorption, scattering, finite solar-disc blur, diffraction and real wave dynamics. See the [refractive index formulation for water](https://iapws.org/technical-guidance/release/Rindex) and the [forward projection method for water caustics](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-2-rendering-water-caustics).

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

`Tests/LightAndMix.gd` covers Snell refraction, ray normalization/bed intersection, wavelength ordering and white-light index collapse, plus rendered checks for uniform flat illumination, wave concentration and separate colour fringes, spectral agreement with the image model, fish-dependent colour, zero-power torch, analytic nitrogen/helium exchange, initial nitrogen washout on oxygen, scene/touch/keyboard manipulation, mixture-divider normalization, profile scrubbing, mixed ceilings, French phone widths and unchanged scenario/history. Native captures show flat/rippled water, different fish rays, trimix loading/ascent and narrow layouts. Existing optics, Bühlmann, profile, lesson, navigation and numerical reference suites provide regression checks.
