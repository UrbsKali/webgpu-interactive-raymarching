# WebGPU Ray-Marching Scene Editor

![Scene Editor Preview](docs/preview.gif)

Live demo: **https://<your-username>.github.io/raymarching/**

A WebGPU-powered, Shadertoy-style editor that lets you ray-march a fully editable 3D scene. Tune spheres and boxes from the UI, see changes instantly through uniform buffers, and pick objects directly in the viewport.

## Features
- Real-time ray marching with arrays of spheres and boxes driven by a Scene uniform buffer (no hardcoded shapes)
- Scene Editor panel with sliders for position/size/radius/rotation and color pickers for every primitive
- Live GPU updates via `queue.writeBuffer` (no recompiles needed for scene tweaks)
- Click-to-select picking that syncs the active object highlight in both the viewport and the UI
- Built-in shader selector and code editor (CodeMirror) for WGSL fragment shaders
- Responsive layout with fullscreen canvas mode

## Tech Stack
- WebGPU + WGSL
- JavaScript (no framework) + Tailwind CDN for styling
- CodeMirror 5 for the shader editor

## Getting Started (Local)
1. Ensure a WebGPU-capable browser (Chrome Canary/Edge with `--enable-unsafe-webgpu`).
2. Serve the project root:
   ```bash
   python -m http.server
   ```
3. Open http://localhost:8000 and select `Ray Marching - Basic` from the shader dropdown.

## GitHub Pages Deployment
1. Commit and push the repository to GitHub.
2. Create a `gh-pages` branch (or enable Pages from the main branch) and point GitHub Pages to the site root.
3. If using a dedicated docs folder, keep asset paths the same or add a `.nojekyll` if needed.
4. Update the **Live demo** link above once published.

## Editing the Scene
- Use the **Scene Editor** panel to move objects, change sizes/radii, and pick colors; the GPU scene buffer updates instantly.
- Click any object in the viewport to select it; the corresponding card highlights and scrolls into view.
- Recompile shaders anytime with the **Compile** button or `Ctrl/Cmd + Enter`.

## Folder Structure
```
raymarching/
├─ index.html          # App shell, UI, WebGPU wiring
└─ shaders/            # WGSL shaders (raymarch_basic, glass, noise variants)
```

## Credits & References
- Inspired by Shadertoy workflows
- SDF/Ray marching fundamentals: https://iquilezles.org/
- WebGPU fundamentals: https://webgpufundamentals.org/
