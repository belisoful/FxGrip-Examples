# What the ports found in FxGrip

Every example of OfxGrip-Examples and AEGrip-Examples exists here twice. `Adapter` runs the plug-in's own code through an adapter of FxGrip. `Native` is the same effect written for FxGrip. What an adapter had to supply itself, and what a direct port had to write by hand, are the gaps. Most are filled, and the ports use what filled them.

## Bugs, all fixed

| Bug | Found by |
|---|---|
| An effect with parameters was never released: it and its parameters held each other | Both adapters |
| Custom controls kept an old value after a reopened project, an Undo, or a write by the plug-in | ColorBox, ColorGrid, HistoGrid, the status lines |
| Parameters nested in a group were not created unless an extension observed the notification | Vignette, Gain, Convolutrix, Transformer |
| The presets menu and the analyzer button did nothing, because their declared type was lost | Grade, Follow |
| An object tracker looked at the picture upside down | Follow |
| A preset merged into the custom value that was there, changed its class, and refused a custom class of the plug-in's own | Grade |
| A replayed step of a simulation showed the bodies at their start, and a simulated step differed from its replay | Bounce |
| `physicsBakeEnabled` set in an initializer had no effect | Bounce |
| Particles born in a shape came back in other places each time a frame was rendered | Snow |
| A generated picture did not change with an input such as the seed | Models: Clouds |
| Tiles of a placed image showed seams with the cubic filter | Move |
| `scheduleInputs:` failed when an override returned an immutable array | Checkout |
| A light's color in the render pointed to freed memory | Resizer |
| The `default` of a plain custom parameter, and a color default in another form, were ignored without a message | Cutout, Ramp, Supervisor |
| A custom value was lost on a host without `FxParameterSettingAPI_v6` | ColorBox, ColorGrid |
| The registered Google Analytics identifier never reached the extension | Remote |
| `FxGripRect.h` did not link from C++, and `FxGripTypes.h` defined `phi` for every file | Both adapters |

These came up only in Motion:

| Bug | Found by |
|---|---|
| An on-screen control could not read a custom parameter: Motion gives a value to a control that names its classes | Cutout |
| The analysis of a frame on the CPU failed, because such a frame names no GPU | HistoGrid |
| The frames of an analysis were read upside down. Motion says that they start with the bottom row, and they start with the top one | HistoGrid, Follow |
| A slider whose default lies beyond its end was missing, without a message | Trail |
| The hidden parameter data was refused after the end of a group, and Motion could crash later | Every effect with a group |
| A 3D layer in a 2D group had no depth, and took the size of the canvas for its own | Product, Bounce, Snow |
| An on-screen text was half as large on a Retina display | Gain |
| The text of an OpenFX overlay was upside down | Gain, with the OfxGrip adapter |
| The OfxGrip adapter gave its effects linear values, where OpenFX hosts give display values | Gain, Exposure, Grade |
| An analysis in the OfxGrip adapter could read no parameter, because Motion refuses reads while it delivers the frames | Follow |
| A value or record written while an effect joined its document was lost: Motion takes none until the callback returns | The control of CircleUI with the AEGrip adapter, Supervisor |
| An effect that the host released during that callback crashed | Every effect, when Motion ended while it loaded projects |

## Features added

| Area | What a port no longer writes |
|---|---|
| Shader images | A mask with invert and mix; whether an image is present, and its bounds; rotation, skew, two scales and an anchor in a placement, for the source too; an output that covers the clip alone, or grows |
| Shader reach | `margin` in image units, `marginPixels` in pixels |
| Shader frames | Fractional offsets with a weight, arrays of frames, frames of an image well, and no current frame when it is not wanted |
| Shutter | `FxGripShutter`, and `shutter` in the metadata |
| Shader values | Arrays, values made from others, textures and buffers of the effect's own, histogram levels, straight color, a cubic filter, included files |
| Before a render | `prepareShaderValues:…`, and typed `decodeColor:` and `decodePoint:` |
| Parameters | `curves` and `pathdata`, flags that follow a menu or toggle, `setValue:atTime:addingKey:` |
| Custom controls | An edit grouped for Undo, `FxGripColorWell`, a status line's `setText:state:` |
| On-screen controls | Lines with a width and dashes, ellipse handles, an anchor from a block, a new path point that follows the drag |
| 3D | A layer hook with the scene and the picture's size, a signature for a simulation, a start and preroll, a bake saved with the project, a soft particle |
| Models | The frame's parameters in each hook, an input margin, output fitted to the image, the source in a generated clip, `FxGripBlockBackend` |
| Extensions | A `trial` license provider with settings, telemetry sinks, a dialog text for each About entry, a relay folder and status, `FxGripWindow.closeHandler` |

## Still open in FxGrip

| Gap | Which example | What the port does |
|---|---|---|
| Particles late in a long clip simulate from the clip's start for each frame | Snow | Nothing; the cost grows with the time |
| A 3D point | Paramarama | A point and a depth slider |
| The size of the image before the first render | Follow, CircleUI, Transformer | The adapters assume 1920 x 1080 |
| A shader that reads at an offset, not evenly around the pixel | Shifter | Its own `sourceTileRect:` |
| A placement at a constant place, or kept to whole pixels | Checkout, Transformer | A value set in code; three lines in the shader |
| An output border in pixels, cut to whole ones | Resizer | Its own `destinationImageRect:` |
| A bare outline of an ellipse | CircleUI | A part of its own |
| A text beside a control that keeps its distance on every side | Gain | Its label is one line lower than the original's |
| A 3D scene in display values. FxGrip's scenes work in linear light | Product, Title, Bounce, Snow | Nothing; edges and lights blend differently |
| The number of the frame as a shader value | Noise | A value set in code |
| A message when a changed menu will not survive a reopen | Supervisor | Turns `manageParameterData` on |

## What FxPlug has no form for

- Transitions and retimers. They are filters with an image well, and filters that read other times.
- Frames asked for inside a render, planes of an image other than color, and an answer that the output is the source.
- The pixels of a frame during a click. An analysis delivers them afterwards.
- Messages between plug-ins, message boxes, progress windows, and a title for a window.
- The clip's name and file, the project's background color, and a call before a save.
- An image well that starts on the effect's own clip, a line between menu entries, a second text beside a checkbox, and hints on parameters.
- The color of a pixel whose alpha is 0.
- Lights in Final Cut Pro.

## What an adapter cannot do

- The AEGrip adapter refuses an analysis of a whole clip. After Effects hands over every frame during the click; the analysis of one frame works.
- The OfxGrip adapter learns which frames a render reads by a trial render on the CPU. An effect without one gets the current frame alone.
- Both register one kind of plug-in for an effect: a filter when it can be one, else a generator.

## How the two ports compare

### In Motion 7.0

Each pair was put on two halves of one picture and looked at on 2026-12-28. The pairs look the same, except:

- **Vector Scale**: After Effects and OpenFX hosts pass motion vectors beside the color. FxPlug has none, so the adapter leaves the clip alone, and the direct port takes the clip itself for the motion pass.
- **Snow**: the flakes of the direct port also fall outside the clip.
- **Title**: the text of the direct port is lower, as below.
- **HistoGrid**: the preview of the direct port is brighter. Motion gives an analysis brighter values than a render.
- **CircleUI**: After Effects draws a crosshair for a point parameter. FxPlug hosts draw none, so the circle's center has no handle with the adapter.
- **Supervisor**: the adapter hides and shows controls when a project opens too, the direct port when a menu changes.

Not tried by hand: a choice in a pop-up menu (Supervisor), and a color picked in the color panel (ColorBox, ColorGrid). Tests cover both. Final Cut Pro has not been tried.

### In the test host

Both ports of each effect were rendered at their default values in the test host, at 160 x 96 pixels and on two frames. 35 of the 41 pairs match within half an 8-bit step.

| Pair | Difference |
|---|---|
| Cutout | None at 1920 x 1080. The original states its path in pixels, the direct port in fractions of the image. |
| Title | The text of the direct port is 11 pixels lower at size 120. The two frameworks measure the height of a line differently. |
| Trail | The first frame differs, the later one does not. The cause is not confirmed; the test host gives frames from before the clip. |
| Bounce, Snow, PathMaster | Not compared. The test host has no 3D or path service for one of the two. |
