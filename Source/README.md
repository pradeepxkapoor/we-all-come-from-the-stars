# Building We All Come From the Stars

The camera follows one glint from the surface of an eye into the life of a star, the formation of a planet and the passage of oxygen through a body. A figure on the shore looks up at the same light.

[Illustrated guide](Companion/index.html) · [Cue sheet](Cue%20sheet.csv) · [Science notes](SCIENCE.md) · [Screening notes](CHECKS.md) · [Credits](CREDITS.md)

## Start with the production files

Download [the production ZIP](https://github.com/pradeepxkapoor/we-all-come-from-the-stars/releases/download/film/Production.zip) and extract it into a fresh folder. Keep the **Source** and **Film** folders beside each other. The ZIP includes the computed fields, texture maps, recorded samples and the score. The Git checkout keeps the code and guide small by leaving the large inputs in this download.

Run commands from the folder that contains **Source** and **Film**. The first command checks all supplied source and score files against the manifest. The second checks geometry, sound and simulation data. Both work without a graphics device.

~~~sh
python -B Source/build.py verify
uv run --no-project --python 3.12 --with-requirements Source/requirements.txt python -B Source/check_inputs.py
~~~

Use Python 3.12 with the packages in [requirements.txt](requirements.txt), plus FFmpeg and ffprobe. You can replace the leading python in the examples with the uv command above, up to and including the -B flag.

## Make the film

The picture was rendered in the cloud on an NVIDIA RTX PRO 6000 Blackwell with 96 GB of memory. Use the cloud machine for all picture work, including previews. The renderer needs desktop OpenGL 4.3 or later, hardware EGL on Linux and FFmpeg with NVIDIA encoding. Set the device check in the same shell.

~~~sh
export STARS_EXPECT_GPU='RTX PRO 6000 Blackwell'
python Source/build.py master --codec nv
~~~

The build writes a silent picture, a 1920 × 1080 movie with the supplied stereo mix, and a credit file in Rebuild/master. A fresh render can differ slightly with the graphics driver and encoder. Use [the finished film](https://github.com/pradeepxkapoor/we-all-come-from-the-stars/releases/download/film/We-All-Come-From-the-Stars.mp4) for the exact screening copy.

To divide the job into six sections, use this command instead. Frame numbers and the camera clock stay continuous at the joins.

~~~sh
python Source/sections.py 1 2 3 4 5 6 finish --out Rebuild/Sections --codec nv
~~~

The sections start at 0, 33, 45, 63, 72 and 81 seconds. You can resume by listing the missing section numbers and finish. Keep the same output folder and codec.

## Production tools

| Work | Tools | What we made |
| --- | --- | --- |
| Planning and review | Voyager and Codex | A timed shot plan and the scripts that coordinate the journey |
| Scene design | Python, Blender, OpenGL and GLSL | A virtual camera, animated scenes and the figure on the shore |
| Motion and light | CUDA, PyTorch, NumPy and compute shaders | The movement of gas, water, sunlight, fish and cells |
| Sound | MIDI, Python, SciPy and SoundFile | Music and environmental sounds timed to the image |
| Assembly and review | FFmpeg, ffprobe, OpenCV and Pillow | A stereo master, frame measurements and motion checks |

## Work on a few frames

For a short, seekable piece of the picture use the lower-level renderer. Frame numbers are zero-based and the end is exclusive. The example renders precisely two seconds around the closest manta. No advance from the beginning is needed.

```sh
python Source/render.py --width 1920 --production --from-frame 1176 --to-frame 1224 --codec png --out Rebuild/Wing
python Source/render.py --width 960 --samples 5 --quality 0.92 --times 54.6 54.9 55.1 55.4 --out Rebuild/Bell
```

- Frame i is exposed around (i + 0.5) / 24 seconds. A named still uses the exact time requested. Still filenames are seconds rounded to milliseconds.
- The renderer also accepts `--codec lossless` with an MKV path for FFV1, or an H.264 encoder and an MP4 path. PNG output is a folder. Choose unused destinations. The low-level image and cache writers replace matching files.
- Add `--solo tide`, `--solo nova` or another key from `CUTS` in [render.py](render.py) to inspect one pass in its active interval. Remove this option for transitions. A direct render has no sound.
- Use [journey.py](journey.py) to change when something happens. Its monotone cubic maps film seconds to local study time. The inverse maps events back to the score. The opening and animal paths also use absolute film seconds. When changing those, check the timing in the marine camera, the entry into the eye and the music.
- The renderer evaluates each shutter sample in both active scenes, using shared pixel coverage in [shot.glsl](shaders/shot.glsl). Film time, a matching arc or a foreground object maintain the impression of one take. This is a continuous edit across 17 passes. It cannot be navigated as one common physical space.
- The production setting is 1.89. Each moving frame uses 22 to 64 exposure samples per pixel. The title uses five. The shutter normally covers 0.46 of a frame, with shorter exposures on fast passages. The lens combines the samples before applying soft scatter, a highlight rolloff, vignette and grain. The final encode uses BT.709.


## What to edit

Across the picture, [lens.glsl](shaders/lens.glsl) lifts muted colors after exposure and before grain. It preserves the hue of bright orange and red subjects near the display limits and gives the portraits a gentler treatment. The end title stays white.

| Time in seconds | Implementation | What it controls |
| --- | --- | --- |
| 0–6 and 70–80 | `inlet.glsl`, `visitor.glsl`, `iris.glsl`, `eye.glsl`, `profile.glsl`, `projection.glsl`, `cornea.glsl` | Iris relief, corneal refraction, tear reflection, skin projection, camera turn and passing lashes |
| 6–19 | `web.py`, `convection.py`, `origins.glsl`, `sun.glsl`, `furnace.glsl` | Gravity, ignition, granulation, small jets at the limb and turbulent interior fields |
| 19–30 | `carbon.glsl`, `collapse.glsl`, `shock.py`, `shock.comp`, `nova.glsl` | Helium fusion, infalling streams, a hot wind belt and the later shock |
| 30–34 | `curvature.glsl`, `dust.glsl` | Curved light paths through orbiting gas and the turn toward a separate cloud |
| 33–41 | `dust.glsl`, `orbit.glsl`, `clasts.glsl`, `world.glsl` | Dust settling and casting shadows, rock relief and four streams of debris |
| 41–47 | `world.glsl`, `impact.py`, `impact.comp`, `atmosphere.glsl` | Impact plume, darkening rock, steam, the first basins, moving cloud shadows and the descent |
| 46–55 | `oceanfield.py`, `swell.comp`, `swell.glsl`, `tide.glsl`, `photons.py`, `photons.comp`, `sunwater.glsl`, `shoal.py`, `marine.py`, `swim.vert`, `scales.frag`, `medusa.py`, `bell.vert`, `bell.frag` | Wave spectrum, reflections, foam, refracted light, shadows of a shoal and three rays, translucent jellies |
| 55–63 | `cells.glsl`, `valves.glsl`, `geometry.py`, `envelope.py`, `heme.glsl`, `crowding.glsl`, `erythrocyte.glsl` | Diatoms, dividing cell, oxyhemoglobin geometry and the transition from the protein to the red cell membrane |
| 63–73 | `bloodflow.py`, `blood.glsl`, `physiology.py`, `stroma.py`, `optics.py`, `trajectory.glsl`, `tissue.glsl` | Light through moving red cells, pulsed flow, the path through the vessel wall, nerve branches and iris fibers |
| 79–90 | `Observer.blend`, `observer.py`, `observer.glsl`, `relief.py`, `fjord.comp`, `shore.glsl`, `visitor.glsl`, `lettering.py`, `title.glsl` | Distant figure, coastal relief, wet rocks, reflected light from the night sky, meteor and closing title |

The shader files are in `Source/shaders`. Python assembles the shared definitions and individual scene functions at runtime. Rebuild the picture after changing them. The editable Blender scene contains just the observer at the shore. The film renderer loads its exported vertices, faces, normals and material indices.

## Music and sound

The [score folder](../Film/Score) has four stereo, 48 kHz floating-point WAV tracks, the complete 24-bit stereo mix, the performance table, an eight-track MIDI file and loudness measurements. Place each WAV at time zero. The individual tracks are captured before the final level rides and bus processing. Adding them together does not reproduce the finished master. The MIDI file conveys the pitched parts. The note envelopes, samples, effects and room are implemented in Python.

- [music.py](music.py) holds the composition and writes the performance and MIDI files. [orchestra.py](orchestra.py) plays the individual sampled instruments and generates the room response.
- [sound.py](sound.py) reads features of the gravity and shock volumes, synthesizes the stellar and marine sound fields, and shapes the included heart and breath recordings. [physiology.py](physiology.py) shares beat times with the moving blood.
- [mix.py](mix.py) creates the four stems, applies gain curves, a frequency-dependent dip during the stellar transient, bass summing, compression and peak management, and writes the final mix. There is no narration.
- To re-master edited stems, put copies of all four 90-second stems in an existing folder with their original names and run `python Source/mix.py --remix --out Rebuild/EditedStems`. This replaces the mix and measurement files in that folder. Keep the 48 kHz sample rate and stereo layout.

## Optional simulation rebuilds

The exact fields used in the film are included. None of these steps is needed to render them. Work in a second extraction if you want to change the simulations. These programs write into their own `Source/data` directories.

The simulations ran on a cloud NVIDIA RTX PRO 6000 Blackwell with 96 GB of memory. The gravity and magnetoconvection experiments need PyTorch for the CUDA route. A CUDA-enabled uv example follows. Choose a backend supported by your driver. The stand-alone shock solver uses OpenGL compute shaders.

```sh
uv run --no-project --python 3.12 --torch-backend cu128 --with torch==2.8.0 --with numpy --with pillow python -B Source/web.py 384 46
uv run --no-project --python 3.12 --torch-backend cu128 --with torch==2.8.0 --with numpy python -B Source/convection.py --size 192 --cache-size 160 --count 25 --start 0.89 --end 2.36
python Source/shock.py 384 224 21
```

The particle code falls back to CPU if CUDA is absent. Convection has a separate `--cpu` path using SciPy. Both full grids demand considerable memory and time. Keep the saved field counts and filenames fixed unless you also edit the loaders and audio controls. For the shock solver use multiples of eight for both spatial sizes.

| Generated data | Shape and meaning |
| --- | --- |
| `web/field_*.npy` | Nine 384³ scalar fields. Each byte represents 38 times the natural logarithm of one plus twice the deposited density, clipped to byte range. |
| `convection/mhd_*.npy` | Twenty-five 160³ four-channel fields. Channels encode thermal anomaly, current magnitude, vorticity magnitude and vertical velocity. |
| `shock/gas_*.npy` | Twenty-one 224³ four-channel fields. Channels encode compressed density and excess pressure, a tracer and speed. |
| `shoal.npy` | 301 poses at 48 Hz for 2,280 fish. Each holds position, length, velocity and a stable random value. |
| `flow.npy` | 361 poses at 60 Hz for 169 cells. Each stores position, radius, local axes and two shading parameters. |
| `protein.npy` | A 176³ four-channel smooth density grid from biological assembly 1HHO. One channel per subunit. |
| `vascular.npz` | 125,585 tapered segments and 65,535 acceleration nodes. The arrays hold a branching vessel, neighboring vessels, nerve and connective tissue details. |
| `observer.npz` | Indexed surface geometry for the shore. The supplied mesh has 65,030 triangles. |

The web and shock projection PNGs are diagnostics. The camera samples the 3D arrays directly. It loads the saved vascular network and builds the molecule, observer hierarchy and planetary debris during rendering. Impact particles are re-integrated per exposure to allow random access. After editing the branching paths in `stroma.py`, run that script again to replace the cached geometry. The input checker verifies the counts for the supplied data.

```sh
python Source/shoal.py
python Source/bloodflow.py
python Source/stroma.py
python Source/envelope.py
python Source/lettering.py
```

To regenerate the original figure, use the first Blender command. To retain edits made in the scene, use **only the second** after saving those edits. It exports visible meshes with evaluated modifiers. Keep the material order intact.

```sh
blender --background --factory-startup --python Source/observer.py
blender --background Source/Observer.blend --python Source/observer.py -- --export
```


## Extract the illustrations and the score chart

The guide uses the decoded frames of the finished film. Its source lives in the Companion folder. The script below needs FFmpeg and the same sound files used for the mix. Run it in a working copy if you want to change the illustrations. Open Companion/index.html in a browser to read or print the guide.

~~~sh
python Source/Companion/pictures.py Film/We-All-Come-From-the-Stars.mp4
python Source/Companion/reader.py Guide.html
~~~

## Check the delivered picture

[Audio measurements](Review/audio.json) include the hash of the film, its stream information and the synchronization checks. [Frame measurements](Review/measurements.csv), [motion](Review/motion.csv) and [the passage table](Review/passages.csv) cover the finished picture.
