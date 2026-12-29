'use strict';

const VIDEO_HOST = 'https://videos.flowpaper.example/';
const videoURL = file => VIDEO_HOST + encodeURIComponent(file);

/** 以 WebGL 繪製內建場景。一個 SceneGL 對應一個 canvas，可在場景間切換。 */
class SceneGL {
  constructor(canvas) {
    this.canvas = canvas;
    this.programs = {};
    this.gl = canvas.getContext('webgl2', { alpha: false, antialias: false, powerPreference: 'low-power' });
    canvas.addEventListener('webglcontextlost', event => event.preventDefault());
    canvas.addEventListener('webglcontextrestored', () => { this.programs = {}; });
  }

  program(id) {
    if (id in this.programs) return this.programs[id];
    const gl = this.gl;
    const scene = SCENES.list.find(s => s.id === id) ?? SCENES.list[0];
    const vertex = `#version 300 es
      void main() {
        vec2 corner = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
        gl_Position = vec4(corner * 2.0 - 1.0, 0.0, 1.0);
      }`;
    const fragment = `#version 300 es
      precision highp float;
      precision highp int;
      #define saturate(x) clamp(x, 0.0, 1.0)
      uniform vec2 resolution;
      uniform float time;
      out vec4 result;
      ${SCENES.shared}
      ${scene.source}
      void main() {
        vec3 color = scene(gl_FragCoord.xy / resolution, gl_FragCoord.xy / resolution.y, time);
        color += (hash21(gl_FragCoord.xy) - 0.5) / 255.0;
        result = vec4(saturate(color), 1.0);
      }`;
    const program = gl.createProgram();
    for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      gl.attachShader(program, shader);
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
      if (gl.isContextLost()) return null;
      throw new Error(`場景 ${id} 編譯失敗：${gl.getProgramInfoLog(program)}`);
    }
    return this.programs[id] = {
      program,
      resolution: gl.getUniformLocation(program, 'resolution'),
      time: gl.getUniformLocation(program, 'time'),
    };
  }

  draw(id, time, width, height) {
    const gl = this.gl;
    if (!gl || gl.isContextLost()) return false;
    const entry = this.program(id);
    if (!entry) return false;
    if (this.canvas.width !== width) this.canvas.width = width;
    if (this.canvas.height !== height) this.canvas.height = height;
    gl.viewport(0, 0, width, height);
    gl.useProgram(entry.program);
    gl.uniform2f(entry.resolution, width, height);
    gl.uniform1f(entry.time, time);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
    return true;
  }
}

/** 依指定更新率呼叫 draw(time)，暫停時完全停止。 */
class Ticker {
  constructor(draw) {
    this.draw = draw;
    this.time = 20; // 不從 0 開始，讓第一個畫面就有層次
    this.fps = 30;
    this.request = 0;
  }

  set playing(value) {
    if (value === (this.request !== 0)) return;
    if (!value) {
      cancelAnimationFrame(this.request);
      this.request = 0;
      return;
    }
    let last = performance.now();
    const step = now => {
      this.request = requestAnimationFrame(step);
      const elapsed = now - last;
      if (elapsed < 1000 / this.fps - 2) return;
      last = now;
      this.time += Math.min(elapsed / 1000, 0.1);
      if (this.time > 14400) this.time = 20; // 維持 float 精度
      this.draw(this.time);
    };
    this.request = requestAnimationFrame(step);
  }
}
