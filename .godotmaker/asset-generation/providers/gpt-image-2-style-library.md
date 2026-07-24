# GPT-Image-2 Style Library External Provider

Use this provider only for the user-approved project override recorded in
`.godotmaker/asset-generation/provider-override.json`.

## Source Generation

Run the project-local adapter. It imports the external skill script without
modifying or copying the global skill and without storing credentials in this
repository.

```powershell
python .godotmaker/asset-generation/tools/generate_landscape.py `
  --prompt-file .godotmaker/asset-generation/prompts/scene_JudgmentView.txt `
  --name scene_JudgmentView `
  --output .godotmaker/asset-generation/sources/scene_JudgmentView_source.png `
  --source-size 1536x1024 `
  --final-size 1280x720 `
  --skip-probe
```

`--skip-probe` skips the external script's disposable square health image and
attempts the requested generation directly. Supported provider-native source
sizes are `1536x1024`, `1024x1536`, and `1024x1024`. Select the closest native
orientation for the final asset, reserve the computed center-crop safe area in
the prompt, then let the adapter crop and proportionally resize. Never request
an unsupported source size and never stretch a returned image.

## Success Contract

1. Parse the adapter's JSON output.
2. Accept only `mode: image_generated`.
3. Reject `prompt_only`, `failed`, missing output files, or missing metadata.
4. Require the provider response to exactly match the requested native source
   size.
5. Require the adapter output to exactly match the planned final size.
6. Require the reported center crop box to match the dry-run result and require
   `stretching: false`.
7. Inspect the output visually before finalization. Regenerate at most once
   when the image violates the prompt or contains text-like artifacts.

For the foundation `scene_JudgmentView` unit specifically, require source size
`1536x1024`, crop box `[0, 80, 1536, 944]`, and final size `1280x720`.

## Finalization

The adapter output is already a validated 16:9 PNG. Finalize it without another
resize:

```powershell
python tools/asset_image_finalize.py `
  --source .godotmaker/asset-generation/sources/scene_JudgmentView_source.png `
  --out references/scene_JudgmentView.png `
  --label scene_JudgmentView `
  --require-aspect 16:9
```

## Metadata

Keep the adapter sidecar beside the source image as
`.godotmaker/asset-generation/sources/<asset>_source.png.json`. The sidecar must
record the external script path, model, requested and returned dimensions,
crop box, final dimensions, prompt path, and output path. It must never contain
an API key or authorization header.

## Generated Chroma-Key Cleanup

Image models may return a visibly magenta background whose pixels are not exact
`#FF00FF`. When a planned extraction source passes composition QA but fails only
for chroma variation or fringe contamination, keep the provider source intact
and create a separate processed RGBA image:

```powershell
python .godotmaker/asset-generation/tools/normalize_chroma_key.py `
  --source <provider-source.png> `
  --out <processed-keyed.png> `
  --report <processed-keyed.json>
```

For scenic layers that must stay out of the right 45 percent text-safe area,
add `--fade-start-x 650 --max-visible-x 704` at `1280x720`. Accept only an
`ok: true` report with zero residual magenta pixels, then inspect the RGBA edge
and composited result visually. Use `asset_sheet_process.py --background
transparent` for processed sheets. Never replace or rewrite the provider source
or its metadata sidecar.
