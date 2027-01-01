# FxGrip Examples

Apple's ten FxPlug 4.3.5 examples, with Apple's support code replaced by [FxGrip](https://github.com/belisoful/FxGrip).

Open [changes/index.html](changes/index.html) in a browser to see what changed. Each example has its own page with line counts, code from both versions, and the differences in behavior.

| Example | What it does |
| --- | --- |
| [Fx3DBox](Fx3DBox) | Draws a box in the host's 3D space |
| [FxBrightness](FxBrightness) | Scales brightness, in Swift |
| [FxBrightnessAnalysis](FxBrightnessAnalysis) | Analyzes a clip and evens out its brightness |
| [FxDynamicRegistration](FxDynamicRegistration) | Registers two filters in code, one with keyframe presets |
| [FxGradientCheckerboard](FxGradientCheckerboard) | Generates a checkerboard with colors or a gradient |
| [FxPictureInPicture](FxPictureInPicture) | Places a second image over the clip |
| [FxShape](FxShape) | Draws shapes with on-screen controls |
| [FxSimpleColorCorrector](FxSimpleColorCorrector) | Tints the clip with a color wheel, in the inspector or a window |
| [FxTemporalBlur](FxTemporalBlur) | Blends three frames |
| [FxTimeCodeGenerator](FxTimeCodeGenerator) | Draws timecode as a generator, a filter, and an image well filter |

## Requirements

- macOS 13.5 or later. FxTimeCodeGenerator needs macOS 14.5.
- Xcode and the FxPlug 4.3.5 SDK, with its `Examples` folder
- A checkout of FxGrip at commit `3dbac68` or later

## Build

This repository holds only the files that FxGrip changes or adds. The other files the examples need are Apple's, and they come from your copy of the SDK.

1. Copy Apple's unchanged files into place. Pass the `Examples` folder from the FxPlug 4.3.5 disk image.

	```bash
	Scripts/add-apple-files.sh "/Volumes/FxPlug SDK/Examples"
	```

2. Build FxGrip into this repository's `Frameworks` folder. The script looks for FxGrip next to this repository.

	```bash
	Scripts/build-fxgrip.sh
	```

	For a checkout in another place, set `FXGRIP_DIR`:

	```bash
	FXGRIP_DIR=/path/to/FxGrip Scripts/build-fxgrip.sh
	```

3. Open an example's Xcode project, choose your development team, and build the `Wrapper Application` target.
4. Run the wrapper application once to register the plug-in.

`Frameworks`, `build`, and the files listed in [Scripts/apple-files.txt](Scripts/apple-files.txt) are not in the repository. Git ignores them.

## Ports of the OfxGrip and AEGrip examples

[Ports](Ports) holds every example of [AEGrip-Examples](https://github.com/belisoful/AEGrip-Examples) and of OfxGrip's examples twice:

- `Adapter` runs the original plug-in's code in Final Cut Pro and Motion, through FxGrip's adapter for OpenFX or After Effects plug-ins.
- `Native` is the same effect written for FxGrip.

[Ports/Gaps.md](Ports/Gaps.md) lists what the ports found in FxGrip and how the two versions compare. They were tried in Motion 7.0 and not yet in Final Cut Pro.

They need FxGrip at commit `f1d4a47` or later, and none of Apple's files:

```bash
Scripts/build-fxgrip.sh --ports
```

Then open `Ports/Ports.xcodeproj` and build `FxGrip Ports`. The app holds four plug-ins, one for each set. For a checkout of FxGrip in another place, set `FXGRIP_DIR` for the script and as a build setting of the project. `Scripts/make-ports-project.rb` writes the project.

## Continuous integration

[.github/workflows/ci.yml](.github/workflows/ci.yml) runs for every push to `main` and every pull request, against FxGrip's `main`.

Two jobs need no secret. One checks that none of Apple's files are in the repository and that the links in its pages work. The other compiles the source of every `Adapter` port.

Everything else includes Apple's FxPlug headers, so the third job runs only with read-only deploy keys for private repositories. Without them it is skipped with a warning.

| Secret | Repository | Needed for |
| --- | --- | --- |
| `FXPLUG_SDK_DEPLOY_KEY` | Apple's FxPlug SDK package | FxGrip, the ports, and the ports' tests |
| `FXFACTORY_SDK_DEPLOY_KEY` | The FxFactory stub that FxGrip links | The same |
| `APPLE_EXAMPLES_DEPLOY_KEY` | Apple's unchanged examples | The ten examples |

The workflow uploads and caches nothing, and the log of a failed build holds the error messages without source lines.

## Compare with Apple's examples

Folders and file names match Apple's, so a folder comparison lines up:

```bash
diff -ru "/path/to/FxPlug Examples/FxShape" FxShape
```

Each project makes the same changes to Apple's settings:

- It links and embeds `FxGrip.framework`, which carries BEFoundation inside. The separate `BEFoundation.framework` supplies headers to the compiler.
- It turns on automatic reference counting in the Objective-C projects.
- It raises the plug-in's deployment target to macOS 13.5, which FxGrip requires. FxTimeCodeGenerator already targets macOS 14.5.
- It copies the `.metal` file into the plug-in as text, because FxGrip reads the parameters from it and compiles it. Fx3DBox still compiles its shaders at build time.
