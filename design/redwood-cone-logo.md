# Coastal redwood cone logo

Source artwork: `assets/images/redwood-cone-logo-refined.png`.

Created with the built-in image_gen tool. This version sits between the detailed realistic illustration and the rejected flat version: broad folded scale faces, uneven rims and dark gaps remain, with fewer internal folds and larger, simpler color areas.

Exports:

- `static/redwood-cone-logo.png`: transparent 512px logo.
- `static/favicon.svg`: existing cone embedded in a flat `#f7f3e9` rounded square (18% corner radius, 4% inset), built deterministically by the export script.
- `static/favicon-16x16.png`, `static/favicon-32x32.png`, `static/favicon-48x48.png`: matching browser icons with transparent outer corners.
- `static/favicon.ico`: embedded 16px, 32px and 48px PNGs.
- `static/apple-touch-icon.png`: 180px icon on ivory.
- `static/safari-pinned-tab.svg`: simplified monochrome cone silhouette for Safari.

Configured in `hugo.yaml` under `params.assets`.

Regenerate exports on macOS with:

```sh
swift -module-cache-path /tmp/blog-swift-cache scripts/export-favicons.swift
```

## Final edit prompt

Make a SMALL simplification of this illustrated redwood cone. Preserve its entire silhouette, tilt, arrangement of irregular scales, broad raised rims and dark gaps. The user wants it only a bit simpler, not flat clipart.

Within each large scale, reduce the current several small color/shadow facets to about 2 or 3 broad connected areas. Keep ONE or TWO main folds or creases per scale. Merge little highlight fragments into a single warm tan rim. Remove fine paper/grain texture and tiny internal color variations. Keep the gently uneven organic edges and restrained dimensional shading. The cone must still resemble folded woody redwood scales, not smooth blobs or geometric tiles.

Retain the current chestnut, ochre and dark umber palette, square framing and transparent background. Preserve the individual scale shapes rather than replacing them with identical symbols. Do not add detail or change the composition. This is a modest step toward simplicity from the supplied image, not a fully flat or minimal redesign. No text, frame, shadow or new objects.

## Header alignment

The header image uses `.74735em` width/height and `vertical-align: -.05295em`, compensating for the transparent padding in the 512px export (painted rows 19–489). The actual EB Garamond Medium H and resized cone were raster-measured in the browser at 24px font size and 2× pixel density: both occupied rows 128–160 (33 physical pixels) on the same baseline. Header image margin is 0px; the transparent image padding supplies a small visible gap. Recheck these values if the logo crop or font changes.
