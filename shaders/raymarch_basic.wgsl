// Ray marched scene driven entirely by Scene uniform
struct Surface {
  dist: f32,
  mat_id: f32,
  color: vec3<f32>,
  object_id: u32,
}

;

fn make_surface(d: f32, mat_id: f32, color: vec3<f32>, object_id: u32) -> Surface {
  return Surface(d, mat_id, color, object_id);
}

const MAX_DIST: f32 = 100.0;
const SURF_DIST: f32 = 0.001;
const MAX_STEPS: i32 = 200;

const MAT_PLANE: f32 = 0.0;
const MAT_SPHERE: f32 = 1.0;
const MAT_BOX: f32 = 2.0;
const MAT_TRIANGLE: f32 = 3.0;
const MAT_SKY_COLOR: vec3<f32> = vec3<f32>(0.7, 0.8, 0.9);
const EDGE_SIZE_PIXELS: f32 = 2.0;
// edge thickness in screen pixels

fn gamma_correct(color: vec3<f32>) -> vec3<f32> {
  return pow(color, vec3<f32>(1.0 / 2.2));
}

fn sd_sphere(p: vec3<f32>, r: f32) -> f32 {
  return length(p) - r;
}

fn sd_box(p: vec3<f32>, b: vec3<f32>) -> f32 {
  let q = abs(p) - b;
  return length(max(q, vec3<f32>(0.0))) + min(max(q.x, max(q.y, q.z)), 0.0);
}

fn sd_plane(p: vec3<f32>, n: vec3<f32>, h: f32) -> f32 {
  return dot(p, n) + h;
}

fn rotate_xyz(p: vec3<f32>, r: vec3<f32>) -> vec3<f32> {
  let cx = cos(r.x);
  let sx = sin(r.x);
  let cy = cos(r.y);
  let sy = sin(r.y);
  let cz = cos(r.z);
  let sz = sin(r.z);
  let m00 = cy * cz;
  let m01 = cz * sx * sy - cx * sz;
  let m02 = cx * cz * sy + sx * sz;
  let m10 = cy * sz;
  let m11 = cx * cz + sx * sy * sz;
  let m12 = - cz * sx + cx * sy * sz;
  let m20 = - sy;
  let m21 = cy * sx;
  let m22 = cx * cy;
  return vec3<f32>(m00 * p.x + m01 * p.y + m02 * p.z, m10 * p.x + m11 * p.y + m12 * p.z, m20 * p.x + m21 * p.y + m22 * p.z,);
}

fn decode_active() -> u32 {
  return scene.activeObject;
}

fn decode_selected() -> u32 {
  let sel = selection.objectId;
  return select(sel, decode_active(), sel == 0xffffffffu);
}

fn surface_color(surface: Surface, p: vec3<f32>) -> vec3<f32> {
  if surface.mat_id == MAT_PLANE {
    let checker = floor(p.x) + floor(p.z);
    let col1 = vec3<f32>(0.9, 0.9, 0.9);
    let col2 = vec3<f32>(0.2, 0.2, 0.2);
    let base = select(col2, col1, i32(checker) % 2 == 0);
    return base;
  }
  else if surface.mat_id == MAT_TRIANGLE {
    return vec3<f32>(0.95, 0.95, 0.95);
  }
  return surface.color;
}

fn highlight(color: vec3<f32>, object_id: u32) -> vec3<f32> {
  if object_id == decode_active() {
    return mix(color, vec3<f32>(1.0, 1.0, 1.0), 0.2);
  }
  return color;
}

fn sd_triangle(p: vec3<f32>, a: vec3<f32>, b: vec3<f32>, c: vec3<f32>) -> f32 {
  // Closest-point distance to a finite triangle (no infinite plane bleed)
  let ab = b - a;
  let ac = c - a;
  let ap = p - a;

  let d1 = dot(ab, ap);
  let d2 = dot(ac, ap);
  if (d1 <= 0.0 && d2 <= 0.0) {
    return length(ap);
  }

  let bp = p - b;
  let d3 = dot(ab, bp);
  let d4 = dot(ac, bp);
  if (d3 >= 0.0 && d4 <= d3) {
    return length(bp);
  }

  let vc = d1 * d4 - d3 * d2;
  if (vc <= 0.0 && d1 >= 0.0 && d3 <= 0.0) {
    let v = d1 / (d1 - d3);
    return length(ap - ab * v);
  }

  let cp = p - c;
  let d5 = dot(ab, cp);
  let d6 = dot(ac, cp);
  if (d6 >= 0.0 && d5 <= d6) {
    return length(cp);
  }

  let vb = d5 * d2 - d1 * d6;
  if (vb <= 0.0 && d2 >= 0.0 && d6 <= 0.0) {
    let w = d2 / (d2 - d6);
    return length(ap - ac * w);
  }

  let va = d3 * d6 - d5 * d4;
  if (va <= 0.0 && (d4 - d3) >= 0.0 && (d5 - d6) >= 0.0) {
    let bc = c - b;
    let w = (d4 - d3) / ((d4 - d3) + (d5 - d6));
    return length(bp - bc * w);
  }

  let n = normalize(cross(ab, ac));
  return abs(dot(ap, n));
}

fn scene_distance(p: vec3<f32>) -> Surface {
  var res = make_surface(MAX_DIST, - 1.0, vec3<f32>(0.5, 0.5, 0.5), 0xffffffffu);

  let plane_dist = sd_plane(p, vec3<f32>(0.0, 1.0, 0.0), 0.55);
  if plane_dist < res.dist {
    res = make_surface(plane_dist, MAT_PLANE, vec3<f32>(0.8, 0.8, 0.8), 0xfffffffeu);
  }

  for (var i: u32 = 0u; i < scene.sphereCount; i++) {
    let s = scene.spheres[i];
    let d = sd_sphere(p - s.pos, s.radius);
    if d < res.dist {
      res = make_surface(d, MAT_SPHERE, s.color, i);
    }
  }

  for (var i: u32 = 0u; i < scene.boxCount; i++) {
    let b = scene.boxes[i];
    let local = rotate_xyz(p - b.center, - b.rotation);
    let d = sd_box(local, b.size);
    if d < res.dist {
      res = make_surface(d, MAT_BOX, b.color, 0x00010000u | i);
    }
  }

  return res;
}

fn scene_distance_selected(p: vec3<f32>, sel_id: u32) -> Surface {
  // Only evaluate the currently selected object; everyone else is treated as empty space.
  var res = make_surface(MAX_DIST, - 1.0, vec3<f32>(0.0), 0xffffffffu);

  // decode id: high bits encode kind (0 sphere, 1 box), low bits index
  let kind = sel_id >> 16u;
  let idx = sel_id & 0xffffu;

  if kind == 0u && idx < scene.sphereCount {
    let s = scene.spheres[idx];
    let d = sd_sphere(p - s.pos, s.radius);
    res = make_surface(d, MAT_SPHERE, s.color, sel_id);
  }
  else if kind == 1u && idx < scene.boxCount {
    let b = scene.boxes[idx];
    let local = rotate_xyz(p - b.center, - b.rotation);
    let d = sd_box(local, b.size);
    res = make_surface(d, MAT_BOX, b.color, sel_id);
  }

  return res;
}

fn ray_march(ro: vec3<f32>, rd: vec3<f32>) -> Surface {
  var total = 0.0;
  var hit = make_surface(MAX_DIST, - 1.0, vec3<f32>(0.0), 0xffffffffu);
  for (var i = 0; i < MAX_STEPS; i++) {
    let p = ro + rd * total;
    let surface = scene_distance(p);
    total += surface.dist;
    hit = surface;
    if surface.dist < SURF_DIST || total > MAX_DIST {
      break;
    }
  }
  hit.dist = total;
  return hit;
}

fn ray_march_selected(ro: vec3<f32>, rd: vec3<f32>, sel_id: u32) -> Surface {
  var total = 0.0;
  var hit = make_surface(MAX_DIST, - 1.0, vec3<f32>(0.0), 0xffffffffu);
  for (var i = 0; i < MAX_STEPS; i++) {
    let p = ro + rd * total;
    let surface = scene_distance_selected(p, sel_id);
    total += surface.dist;
    hit = surface;
    if surface.dist < SURF_DIST || total > MAX_DIST {
      break;
    }
  }
  hit.dist = total;
  return hit;
}

fn get_normal(p: vec3<f32>) -> vec3<f32> {
  let e = vec2<f32>(0.001, 0.0);
  let n = vec3<f32>(scene_distance(p + e.xyy).dist - scene_distance(p - e.xyy).dist, scene_distance(p + e.yxy).dist - scene_distance(p - e.yxy).dist, scene_distance(p + e.yyx).dist - scene_distance(p - e.yyx).dist,);
  return normalize(n);
}

@fragment
fn fs_main(@builtin(position) fragCoord: vec4<f32>) -> @location(0) vec4<f32> {
  let uv = (fragCoord.xy - uniforms.resolution * 0.5) / min(uniforms.resolution.x, uniforms.resolution.y);
  let cam_pos = uniforms.cameraPos;
  let cam_target = uniforms.cameraTarget;
  let cam_up_hint = uniforms.cameraUp;

  let cam_forward = normalize(cam_target - cam_pos);
  let cam_right = normalize(cross(cam_forward, cam_up_hint));
  let cam_up = cross(cam_right, cam_forward);

  let focal_length = 1.5;
  let rd = normalize(cam_right * uv.x - cam_up * uv.y + cam_forward * focal_length);

  let result = ray_march(cam_pos, rd);

  if result.dist < MAX_DIST {
    let hit_pos = cam_pos + rd * result.dist;
    let normal = get_normal(hit_pos);

    let light_pos = vec3<f32>(2.0, 5.0, - 1.0);
    let light_dir = normalize(light_pos - hit_pos);
    let diffuse = max(dot(normal, light_dir), 0.0);

    let shadow_origin = hit_pos + normal * 0.01;
    let shadow_surface = ray_march(shadow_origin, light_dir);
    let shadow = select(0.3, 1.0, shadow_surface.dist > length(light_pos - shadow_origin));

    let base_color = surface_color(result, hit_pos);
    let albedo = highlight(base_color, result.object_id);
    let phong = albedo * (0.2 + diffuse * shadow * 0.8);

    let fog = exp(- result.dist * 0.02);
    let color = mix(MAT_SKY_COLOR, phong, fog);
    return vec4<f32>(gamma_correct(color), 1.0);
  }

  let sky = mix(MAT_SKY_COLOR, MAT_SKY_COLOR * 0.85, uv.y * 0.5 + 0.5);
  return vec4<f32>(gamma_correct(sky), 1.0);
}

@fragment
fn fs_edge(@builtin(position) fragCoord: vec4<f32>) -> @location(0) vec4<f32> {
  let uv = (fragCoord.xy - uniforms.resolution * 0.5) / min(uniforms.resolution.x, uniforms.resolution.y);
  let cam_pos = uniforms.cameraPos;
  let cam_target = uniforms.cameraTarget;
  let cam_up_hint = uniforms.cameraUp;

  let cam_forward = normalize(cam_target - cam_pos);
  let cam_right = normalize(cross(cam_forward, cam_up_hint));
  let cam_up = cross(cam_right, cam_forward);

  let focal_length = 1.5;
  let rd_center = normalize(cam_right * uv.x - cam_up * uv.y + cam_forward * focal_length);
  let pixel_step = EDGE_SIZE_PIXELS / min(uniforms.resolution.x, uniforms.resolution.y);
  let uv_right = uv + vec2<f32>(pixel_step, 0.0);
  let uv_down = uv + vec2<f32>(0.0, pixel_step);
  let rd_right = normalize(cam_right * uv_right.x - cam_up * uv_right.y + cam_forward * focal_length);
  let rd_down = normalize(cam_right * uv_down.x - cam_up * uv_down.y + cam_forward * focal_length);

  let active_id = decode_selected();
  let center = ray_march_selected(cam_pos, rd_center, active_id);
  let right = ray_march_selected(cam_pos, rd_right, active_id);
  let down = ray_march_selected(cam_pos, rd_down, active_id);

  let center_mask = select(0.0, 1.0, center.dist < MAX_DIST && center.object_id == active_id);
  let right_mask = select(0.0, 1.0, right.dist < MAX_DIST && right.object_id == active_id);
  let down_mask = select(0.0, 1.0, down.dist < MAX_DIST && down.object_id == active_id);

  let edge_strength = min(1.0, abs(center_mask - right_mask) + abs(center_mask - down_mask));
  if edge_strength > 0.0 {
    if edge_strength > 0.0 {
      return vec4<f32>(1.0, 1.0, 1.0, edge_strength * 0.85);
    }
  }
  return vec4<f32>(0.0);
}
