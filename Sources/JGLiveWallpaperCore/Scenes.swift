/// 內建場景。每個場景是一段 Metal 函式 `float3 scene(float2 uv, float2 p, float t)`：
/// uv 為 0...1（左下為原點），p 以畫面高度為單位（p.x 範圍 0...長寬比），t 為秒數。
public struct WallpaperScene: Identifiable, Sendable {
    public let id: String
    /// 繁體中文名稱，同時是翻譯用的鍵。
    public let name: String
    let body: String

    public var metalSource: String { Self.header + body + Self.footer }

    public static func named(_ id: String) -> WallpaperScene? { all.first { $0.id == id } }

    public static let all: [WallpaperScene] = [
        WallpaperScene(id: "aurora", name: "極光", body: aurora),
        WallpaperScene(id: "sunset", name: "落日海面", body: sunset),
        WallpaperScene(id: "nebula", name: "星雲", body: nebula),
        WallpaperScene(id: "silk", name: "流光絲綢", body: silk),
        WallpaperScene(id: "rain", name: "城市夜雨", body: rain),
        WallpaperScene(id: "fireflies", name: "螢火山谷", body: fireflies),
    ]

    static let header = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms { float2 resolution; float time; float padding; };
    struct VertexOut { float4 position [[position]]; };

    vertex VertexOut fullscreenVertex(uint id [[vertex_id]]) {
        float2 corner = float2(float((id << 1) & 2), float(id & 2));
        VertexOut out;
        out.position = float4(corner * 2.0 - 1.0, 0.0, 1.0);
        return out;
    }

    // SHARED
    static float hash21(float2 p) {
        float3 q = fract(float3(p.x, p.y, p.x) * 0.1031);
        q += dot(q, q.yzx + 33.33);
        return fract((q.x + q.y) * q.z);
    }
    static float valueNoise(float2 p) {
        float2 i = floor(p);
        float2 f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        return mix(mix(hash21(i), hash21(i + float2(1.0, 0.0)), f.x),
                   mix(hash21(i + float2(0.0, 1.0)), hash21(i + float2(1.0, 1.0)), f.x), f.y);
    }
    static float fbm(float2 p) {
        float sum = 0.0;
        float amp = 0.5;
        for (int i = 0; i < 5; i++) {
            sum += amp * valueNoise(p);
            p = float2(p.x * 1.6 - p.y * 1.2, p.x * 1.2 + p.y * 1.6) + 7.3;
            amp *= 0.5;
        }
        return sum;
    }
    static float stars(float2 p, float density, float t) {
        float2 cell = floor(p * density);
        float2 f = fract(p * density) - 0.5;
        float seed = hash21(cell);
        float2 offset = (float2(hash21(cell + 11.7), hash21(cell + 47.1)) - 0.5) * 0.7;
        float twinkle = 0.65 + 0.35 * sin(t * (0.5 + seed * 2.0) + seed * 60.0);
        float d = length(f - offset);
        return step(0.8, seed) * (1.0 - smoothstep(0.0, 0.10, d)) * twinkle * (seed - 0.75) * 4.0;
    }

    """

    static let footer = """

    // END
    fragment float4 sceneFragment(VertexOut in [[stage_in]], constant Uniforms &u [[buffer(0)]]) {
        float2 pixel = float2(in.position.x, u.resolution.y - in.position.y);
        float3 color = scene(pixel / u.resolution, pixel / u.resolution.y, u.time);
        // 微量雜訊，避免暗部漸層出現色帶
        color += (hash21(pixel) - 0.5) / 255.0;
        return float4(saturate(color), 1.0);
    }
    """

    static let aurora = """
    float3 scene(float2 uv, float2 p, float t) {
        float3 col = mix(float3(0.02, 0.06, 0.13), float3(0.005, 0.012, 0.05), uv.y);
        col += float3(0.8, 0.9, 1.0) * stars(p, 38.0, t) * smoothstep(0.25, 0.6, uv.y);
        for (int i = 0; i < 3; i++) {
            float k = float(i);
            float x = p.x * (1.0 + k * 0.25) + k * 5.0;
            float base = 0.36 + k * 0.11
                + 0.16 * (valueNoise(float2(x * 1.3 - t * 0.04, t * 0.05 + k * 9.0)) - 0.5) * 2.0
                + 0.03 * sin(x * 5.0 + t * 0.25);
            float h = uv.y - base;
            float warp = x + 0.25 * valueNoise(float2(x * 2.0, t * 0.08));
            float rays = 0.35 + 0.65 * valueNoise(float2(warp * 22.0 + t * 0.15, t * 0.2 + k * 3.0));
            float body = smoothstep(-0.02, 0.03, h) * exp(-max(h, 0.0) * (4.5 + 3.0 * rays));
            float patches = smoothstep(0.2, 0.75, valueNoise(float2(x * 1.1 + t * 0.03, k * 4.0 + t * 0.03)));
            float3 tint = mix(float3(0.10, 0.95, 0.55), float3(0.50, 0.22, 0.95), saturate(h * 2.6 + k * 0.12));
            col += tint * body * rays * patches * (0.85 - k * 0.15);
        }
        float far = 0.17 + 0.13 * fbm(float2(p.x * 2.2 + 3.0, 1.0));
        float near = 0.06 + 0.15 * fbm(float2(p.x * 3.4 + 20.0, 5.0));
        col = mix(col, float3(0.018, 0.045, 0.075), 1.0 - smoothstep(far, far + 0.003, uv.y));
        col = mix(col, float3(0.006, 0.014, 0.028), 1.0 - smoothstep(near, near + 0.003, uv.y));
        return col;
    }
    """

    static let sunset = """
    static float3 dusk(float2 q, float2 sun) {
        float h = saturate(q.y);
        float3 c = mix(float3(1.0, 0.55, 0.28), float3(0.72, 0.28, 0.42), smoothstep(0.0, 0.32, h));
        c = mix(c, float3(0.13, 0.12, 0.33), smoothstep(0.22, 0.75, h));
        float d = length(q - sun);
        c += float3(1.0, 0.55, 0.22) * exp(-d * 5.0) * 0.65;
        return c;
    }
    float3 scene(float2 uv, float2 p, float t) {
        float aspect = p.x / max(uv.x, 0.0001);
        float horizon = 0.40;
        float2 sun = float2(aspect * 0.5, 0.10);
        float2 q = float2(p.x, uv.y - horizon);
        if (q.y > 0.0) {
            float3 col = dusk(q, sun);
            col = mix(col, float3(1.0, 0.90, 0.68), 1.0 - smoothstep(0.058, 0.062, length(q - sun)));
            float cloud = fbm(float2(q.x * 1.6 + t * 0.012, q.y * 9.0 - t * 0.004));
            float mask = smoothstep(0.50, 0.78, cloud) * smoothstep(0.02, 0.16, q.y);
            return mix(col, float3(0.98, 0.50, 0.40) * (0.55 + 0.5 * exp(-length(q - sun) * 2.5)), mask * 0.75);
        }
        float depth = 0.12 / (0.012 - q.y);
        float2 w = float2((p.x - sun.x) * depth * 2.2, depth * 5.0);
        float wave = valueNoise(w * float2(1.0, 1.6) + float2(t * 0.25, t * 0.7))
                   + 0.5 * valueNoise(w * float2(2.3, 3.1) + float2(-t * 0.35, t * 1.0)) - 0.75;
        float flatness = saturate(-q.y * 6.0);
        float2 r = float2(q.x + wave * 0.05, -q.y + wave * 0.16 * flatness);
        float3 col = dusk(r, sun) * mix(0.80, 0.42, saturate(-q.y * 2.6));
        col = mix(col, float3(0.05, 0.09, 0.22), saturate(-q.y * 1.7));
        float lane = exp(-pow(abs(p.x - sun.x) / (0.07 - q.y * 0.45), 2.0));
        float glint = smoothstep(0.02, 0.42, wave + 0.12);
        col += float3(1.0, 0.68, 0.36) * lane * glint * 0.95;
        return col;
    }
    """

    static let nebula = """
    float3 scene(float2 uv, float2 p, float t) {
        float2 q = p * 1.7 + float2(t * 0.006, t * 0.003);
        float2 warp = float2(fbm(q + float2(0.0, t * 0.012)), fbm(q + float2(5.2, 1.3 - t * 0.010)));
        float cloud = fbm(q + 2.2 * warp);
        float detail = fbm(q * 2.4 + 3.0 * warp + 9.0);
        float3 col = float3(0.010, 0.012, 0.035);
        col = mix(col, float3(0.16, 0.10, 0.42), smoothstep(0.30, 0.70, cloud));
        col = mix(col, float3(0.75, 0.22, 0.48), smoothstep(0.48, 0.78, cloud) * smoothstep(0.30, 0.65, warp.x));
        col = mix(col, float3(0.10, 0.48, 0.70), smoothstep(0.45, 0.70, warp.y) * smoothstep(0.35, 0.65, detail) * 0.65);
        col += float3(1.0, 0.68, 0.48) * pow(smoothstep(0.55, 0.88, cloud), 2.0) * 0.7;
        col *= 0.55 + 0.75 * detail;
        float2 drift = float2(t * 0.002, 0.0);
        col += float3(0.85, 0.92, 1.0) * stars(p + drift, 60.0, t) * 0.7;
        col += float3(1.0, 0.92, 0.82) * stars(p + drift * 2.0 + 3.7, 22.0, t);
        return col;
    }
    """

    static let silk = """
    float3 scene(float2 uv, float2 p, float t) {
        float2 q = p * 1.3;
        float s = t * 0.09;
        for (int i = 1; i < 5; i++) {
            float k = float(i);
            q.x += 0.42 / k * sin(k * 1.7 * q.y + s * 1.3 + k * 1.9);
            q.y += 0.42 / k * cos(k * 1.5 * q.x - s + k * 0.7);
        }
        float a = 0.5 + 0.5 * sin(q.x * 1.6 + s);
        float b = 0.5 + 0.5 * sin(q.y * 1.9 - s * 0.8 + 1.0);
        float3 col = mix(float3(0.07, 0.09, 0.32), float3(0.12, 0.45, 0.75), a);
        col = mix(col, float3(0.93, 0.35, 0.52), b * b * 0.85);
        col = mix(col, float3(1.0, 0.70, 0.42), smoothstep(0.55, 1.0, a * b) * 0.8);
        float sheen = pow(0.5 + 0.5 * sin((q.x + q.y) * 4.0), 8.0);
        return col * (0.82 + 0.18 * uv.y) + sheen * 0.08;
    }
    """

    static let rain = """
    static float3 city(float2 p, float t) {
        float3 col = mix(float3(0.075, 0.055, 0.125), float3(0.015, 0.022, 0.065), saturate(p.y));
        for (int layer = 0; layer < 3; layer++) {
            float k = float(layer);
            float size = 5.0 + k * 2.5;
            float2 g = float2(p.x * size + k * 3.7, p.y * size);
            float2 base = floor(g);
            for (int x = -1; x < 2; x++) {
                for (int y = -1; y < 2; y++) {
                    float2 id = base + float2(float(x), float(y));
                    float seed = hash21(id + k * 31.0);
                    float height = (id.y + 0.5) / size;
                    if (seed < 0.45 || height > 0.72) { continue; }
                    float2 c = id + 0.5 + (float2(hash21(id + 3.1), hash21(id + 8.6)) - 0.5) * 0.8;
                    float r = 0.24 + 0.26 * hash21(id + 5.5);
                    float d = length(g - c);
                    float disc = (1.0 - smoothstep(r * 0.86, r, d)) * (0.62 + 0.38 * smoothstep(r * 0.5, r * 0.9, d));
                    float pick = hash21(id + 17.0 + k);
                    float3 tint = pick < 0.5 ? float3(1.0, 0.58, 0.22) : (pick < 0.75 ? float3(0.95, 0.20, 0.30) : float3(0.22, 0.62, 0.95));
                    float glow = 0.75 + 0.25 * sin(t * (0.3 + seed) + seed * 40.0);
                    col += tint * disc * glow * (0.34 - k * 0.07) * (1.0 - smoothstep(0.35, 0.72, height));
                }
            }
        }
        return col;
    }
    // xy：折射位移，z：水滴遮罩
    static float3 slidingDrops(float2 p, float t, float scale) {
        float2 g = float2(p.x * scale, p.y * scale * 0.22);
        float column = floor(g.x);
        g.y += t * (0.035 + 0.05 * hash21(float2(column, 2.0))) + hash21(float2(column, 7.0)) * 9.0;
        float2 id = float2(column, floor(g.y));
        float2 f = float2(fract(g.x) - 0.5, fract(g.y));
        float seed = hash21(id + 0.5);
        if (seed < 0.45) { return float3(0.0); }
        float x = (hash21(id + 4.0) - 0.5) * 0.5 + 0.05 * sin(f.y * 14.0 + seed * 20.0);
        float2 d = float2(f.x - x, (f.y - 0.18) / 0.22);
        float radius = 0.10 + 0.07 * hash21(id + 9.0);
        float head = 1.0 - smoothstep(radius * 0.75, radius, length(d));
        float trail = (1.0 - smoothstep(0.02, 0.05, abs(d.x))) * smoothstep(0.18, 0.24, f.y) * (1.0 - smoothstep(0.3, 0.9, f.y));
        return float3(d * head * 2.6 + float2(d.x * trail * 2.0, 0.0), max(head, trail * 0.45));
    }
    static float3 stillDrops(float2 p, float t, float scale) {
        float2 g = p * scale;
        float2 id = floor(g);
        float2 f = fract(g) - 0.5;
        float seed = hash21(id + 21.0);
        float2 d = f - (float2(hash21(id + 1.0), hash21(id + 2.0)) - 0.5) * 0.6;
        float life = fract(t * 0.03 * (0.5 + seed) + seed * 10.0);
        float radius = 0.20 * seed * smoothstep(0.0, 0.2, life) * (1.0 - smoothstep(0.85, 1.0, life)) + 0.001;
        float m = (1.0 - smoothstep(radius * 0.7, radius, length(d))) * step(0.5, seed);
        return float3(d * m * 1.8, m);
    }
    float3 scene(float2 uv, float2 p, float t) {
        float3 drops = slidingDrops(p, t, 9.0) + slidingDrops(p + 4.3, t * 1.2, 15.0) * 0.8 + stillDrops(p, t, 30.0);
        float mask = saturate(drops.z);
        float3 col = city(p + drops.xy, t) * (1.0 + 0.45 * mask);
        col += float3(0.55, 0.65, 0.85) * mask * smoothstep(0.05, 0.40, drops.y) * 0.30;
        float2 v = uv - 0.5;
        return col * (1.0 - dot(v, v) * 0.7);
    }
    """

    static let fireflies = """
    float3 scene(float2 uv, float2 p, float t) {
        float aspect = p.x / max(uv.x, 0.0001);
        float3 col = mix(float3(0.24, 0.40, 0.46), float3(0.025, 0.07, 0.15), smoothstep(0.25, 1.0, uv.y));
        float2 moon = float2(aspect * 0.74, 0.78);
        float d = length(p - moon);
        col += float3(0.8, 0.9, 0.85) * stars(p, 34.0, t) * smoothstep(0.55, 0.9, uv.y) * 0.8;
        col += float3(0.55, 0.70, 0.66) * exp(-d * 5.5) * 0.55;
        col = mix(col, float3(0.95, 0.96, 0.86), 1.0 - smoothstep(0.050, 0.053, d));
        for (int i = 0; i < 5; i++) {
            float k = float(i);
            float x = p.x * (1.2 + k * 0.55) + k * 13.7;
            float ridge = 0.50 - k * 0.095 + (0.24 - k * 0.025) * (fbm(float2(x, k * 3.0)) - 0.5);
            ridge += k * 0.004 * valueNoise(float2(x * 45.0, k));
            float3 tint = mix(float3(0.13, 0.27, 0.32), float3(0.008, 0.035, 0.045), k / 4.0);
            float mist = 0.16 * (1.0 - k / 5.0) * fbm(float2(p.x * 2.0 + t * 0.02 * (k + 1.0), uv.y * 5.0 + k));
            float below = saturate((ridge - uv.y) * 4.0);
            col = mix(col, tint + mist * below, 1.0 - smoothstep(ridge, ridge + 0.003, uv.y));
        }
        for (int i = 0; i < 26; i++) {
            float k = float(i);
            float2 seed = float2(hash21(float2(k, 1.0)), hash21(float2(k, 2.0)));
            float2 c = float2(seed.x * aspect, 0.05 + seed.y * 0.38);
            c += float2(0.07 * sin(t * (0.10 + 0.12 * seed.y) + k * 2.1), 0.035 * sin(t * (0.17 + 0.10 * seed.x) + k * 4.7));
            float pulse = smoothstep(0.1, 1.0, 0.5 + 0.5 * sin(t * (0.5 + 0.5 * seed.x) + k * 1.7));
            float r = length(p - c);
            col += float3(0.85, 1.0, 0.38) * pulse * (0.0000045 / (r * r + 0.0000060) + 0.13 * exp(-r * 42.0));
        }
        return col;
    }
    """
}
