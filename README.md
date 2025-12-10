# WebGPU Raymarching Playground

![Demo](showcase.gif)

An interactive WebGPU "Shadertoy"-style playground with editable WGSL shaders, a built-in scene editor (spheres and boxes), and an overlay that highlights the currently selected object.

## Tech stack

- WebGPU + WGSL fragment and vertex stages
- HTML + Tailwind for layout, CodeMirror for inline shader editing
- Vanilla JS for scene management, drag-and-drop primitive placement, and UI wiring

## Key technical decisions

- Two-pass rendering for selection outlines: the main pipeline (`fs_main`) draws the scene to the primary canvas; a second pipeline (`fs_edge`) renders only the active object to a transparent overlay canvas, letting us keep crisp outlines without touching the main color buffer.
- Dedicated GPU buffers for structured data transfer:
  - `uniformBuffer` (per-frame data): resolution, time, mouse, frame count, and camera basis.
  - `sceneBuffer` (scene graph): packed floats/uints describing up to 64 spheres and 64 boxes (position, size, rotation, color, counts, and active object id).
  - `selectionBuffer` (interaction): a tiny uniform that carries the active object id to both pipelines so the edge pass can isolate the selected primitive.
- CPU → GPU sync is explicit: the CPU encodes the scene into typed views once per change, writes with `queue.writeBuffer`, and sets dirty flags so we only upload when necessary.

## Project layout

- `index.html` — WebGPU setup, UI, runtime shader compilation, render loop, and buffer uploads.
- `shaders/manifest.json` — list of available fragment shaders for the dropdown.
- `shaders/*.wgsl` — WGSL sources (noise demos and ray-marching variants with selection-aware edge shader entry points).
- `showcase.gif` — quick visual of the tool in action.

## Getting up and running

1. Use a recent Chrome/Edge with WebGPU enabled (desktop, secure context).
2. From the project root, serve the folder (any static server works). Example with Python:

   ```pwsh
   python -m http.server 8000
   ```

3. Open `http://localhost:8000` in the browser. The UI should load the default shader.
4. Pick a shader from the dropdown, edit, and hit **Compile**. Drag spheres/boxes from the panel onto the canvas to add primitives; selecting one will show an outline from the overlay pass.

### TODO

I've implemented Triangles primitive, in order to import STL files. However, I still need to add the UI part to be able to load and select them.

The STL support will be added later.
