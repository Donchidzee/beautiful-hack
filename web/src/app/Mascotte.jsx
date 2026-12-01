import { useEffect, useRef } from 'react';

// FarmacoSicuro's mascot, drawn in WebGL (ported from the iPhone prototype's Metal shaders): two eyes inspired by a
// pill (top half filled, bottom half outlined), in the app's blue, with a comet of light that slowly circles them and
// sheds small sparkles. It breathes (4 s in, 6 s out), blinks at irregular moments and glances up and aside while it
// thinks. The small avatars next to answers are a light SVG drawing of the same eyes, so a long conversation never
// runs out of WebGL contexts. With «prefers-reduced-motion» it stays still.

const reduced = () => window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
const start = performance.now();
const clock = () => ((performance.now() - start) / 1000) % 10000;
const breath = (t) => { const p = t % 10, s = (x) => 0.5 - 0.5 * Math.cos(Math.PI * x); return p < 4 ? s(p / 4) : 1 - s((p - 4) / 6); };

const vertex = 'attribute vec2 p; void main(){ gl_Position = vec4(p, 0.0, 1.0); }';
const fragment = `
precision highp float;
uniform vec2 uRes; uniform float uT; uniform float uB; uniform float uMood; uniform float uMove; uniform float uComet; uniform vec3 uColour;
float hash21(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y); }
float sdRoundBox(vec2 p, vec2 b, float r){ vec2 q=abs(p)-b+r; return length(max(q,0.0))+min(max(q.x,q.y),0.0)-r; }
float fill(float d, float aa){ return 1.0-smoothstep(-aa,aa,d); }
vec4 over(vec4 dst, vec3 c, float a){ float oa=a+dst.a*(1.0-a); return vec4((c*a+dst.rgb*dst.a*(1.0-a))/max(oa,1e-4), oa); }
float blink(float t){ float seg=floor(t/4.6); float r=hash21(vec2(seg,7.0)); float dt=t-(seg*4.6+0.8+r*3.0);
  float c=smoothstep(0.0,0.07,dt)*(1.0-smoothstep(0.09,0.2,dt));
  if(r>0.72){ float d2=dt-0.32; c=max(c, smoothstep(0.0,0.07,d2)*(1.0-smoothstep(0.09,0.2,d2))); } return 1.0-0.9*c; }
void main(){
  vec2 pos = vec2(gl_FragCoord.x, uRes.y - gl_FragCoord.y); float s = min(uRes.x,uRes.y);
  vec2 p = (pos - uRes*0.5)/(s*0.5); p.y = -p.y; float t = uT*uMove + 2.0; vec4 o = vec4(0.0);
  if (uComet > 0.5) {
    float r=length(p), a=atan(p.y,p.x), w=6.2831853/16.0, th=w*t, R=0.64+0.02*uB;
    vec3 white=vec3(1.0), gold=vec3(1.0,0.80,0.42), sky=vec3(0.35,0.70,1.0), aqua=vec3(0.30,0.85,0.95);
    vec3 L=vec3(0.0); float W=0.0;
    float face=(1.0-smoothstep(R-0.30,R+0.02,r))*(0.20+0.10*uB); L+=white*face; W+=face;
    float d=mod(th-a+6.2831853*8.0,6.2831853);
    if(d<3.6){ float wide=0.016+0.035*min(d,2.0); float tail=exp(-d*1.5)*exp(-pow((r-R)/wide,2.0));
      vec3 c=mix(mix(white,gold,smoothstep(0.0,0.35,d)), mix(aqua,sky,smoothstep(1.0,2.6,d)), smoothstep(0.3,1.3,d)); L+=c*tail; W+=tail; }
    vec2 head=R*vec2(cos(th),sin(th)); float d2=dot(p-head,p-head); float n=exp(-d2/0.0018)*(1.1+0.3*uB), h=exp(-d2/0.02)*0.45;
    L+=mix(white,gold,0.25)*n+sky*h; W+=n+h;
    for(int k=0;k<30;k++){ float fk=float(k); float hh=hash21(vec2(fk,11.0)); float life=2.4+1.8*hh; float l=fract(t/life+hh);
      float ang=w*(t-l*life)-0.12-0.30*hh-l*(0.20+0.15*hh); float dist=R+0.01+l*(0.14+0.16*hh)*(hh>0.85?-0.6:1.0);
      vec2 q=p-dist*vec2(cos(ang),sin(ang)); float sz=0.016*(1.0-0.5*l)*(0.7+0.6*hh); float core=exp(-dot(q,q)/(sz*sz));
      float cross=0.5*(exp(-abs(q.x)/(sz*0.3))*exp(-abs(q.y)/(sz*3.2))+exp(-abs(q.y)/(sz*0.3))*exp(-abs(q.x)/(sz*3.2)));
      float I=(core+cross*0.55)*pow(1.0-l,1.7)*(0.7+0.3*sin(t*2.6+fk*1.7)); L+=(hh<0.34?gold:(hh<0.67?sky:white))*I; W+=I; }
    o = vec4(L/max(W,1e-4), clamp(W,0.0,1.0)*(1.0-smoothstep(0.94,1.0,r)));
  }
  float scale = uComet > 0.5 ? 0.36 : 0.85; vec2 e = p/scale; float aa = 2.4/(s*0.5*scale);
  float open = uMove>0.5 ? blink(t) : 1.0;
  vec2 look = vec2(0.05*sin(t*0.27), 0.035*sin(t*0.19+2.0))*uMove;
  if(uMood>1.5){ look += vec2(0.14,0.12); open = mix(1.0,open,0.5); }
  float happy = (uMood>0.5 && uMood<1.5) ? 1.0 : 0.0;
  for(int i=0;i<2;i++){ float fi = i==0 ? -1.0 : 1.0;
    vec2 q = e-(vec2(0.62*fi,0.0)+look); float an=happy*0.55*fi;
    vec2 qr = vec2(cos(an)*q.x-sin(an)*q.y, sin(an)*q.x+cos(an)*q.y);
    float h = 0.46*open*(1.0-0.18*happy), rr = 0.20*min(1.0,open*2.2); float d = sdRoundBox(qr, vec2(0.20,h), rr);
    o = over(o, vec3(1.0), exp(-max(d,0.0)*7.0)*(0.16+0.20*uB));
    float top = fill(d,aa)*smoothstep(-aa,aa,qr.y); float line = 1.0-smoothstep(0.045-aa,0.045+aa,abs(d+0.0225));
    o = over(o, uColour, max(top,line));
  }
  gl_FragColor = vec4(o.rgb*o.a, o.a);
}`;

function program(gl) {
  const compile = (type, source) => { const s = gl.createShader(type); gl.shaderSource(s, source); gl.compileShader(s); return s; };
  const p = gl.createProgram();
  gl.attachShader(p, compile(gl.VERTEX_SHADER, vertex)); gl.attachShader(p, compile(gl.FRAGMENT_SHADER, fragment)); gl.linkProgram(p);
  if (!gl.getProgramParameter(p, gl.LINK_STATUS)) return null;
  gl.useProgram(p);
  const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
  const at = gl.getAttribLocation(p, 'p'); gl.enableVertexAttribArray(at); gl.vertexAttribPointer(at, 2, gl.FLOAT, false, 0, 0);
  const u = (n) => gl.getUniformLocation(p, n);
  return { res: u('uRes'), t: u('uT'), b: u('uB'), mood: u('uMood'), move: u('uMove'), comet: u('uComet'), colour: u('uColour') };
}

function draw(gl, u, canvas, { mood, moving, comet, size }) {
  // From the mascot's own size, not the layout: a still avatar is drawn before the page has laid it out.
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const w = Math.max(1, Math.round(size * dpr)), h = w;
  if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
  gl.viewport(0, 0, w, h); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
  const t = clock();
  gl.uniform2f(u.res, w, h); gl.uniform1f(u.t, t); gl.uniform1f(u.b, moving ? breath(t) : 0.5);
  gl.uniform1f(u.mood, mood); gl.uniform1f(u.move, moving ? 1 : 0); gl.uniform1f(u.comet, comet ? 1 : 0);
  gl.uniform3f(u.colour, 0.0, 0.533, 1.0);
  gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
}

/** The live mascot (WebGL): the welcome's big face with the comet, and the thinking face. still = drawn once. */
export function Mascotte({ size, still = false, thinking = false, happy = false }) {
  const canvas = useRef(null);
  const mood = thinking ? 2 : happy ? 1 : 0;
  const comet = size >= 90;
  const moving = !still && !reduced();

  useEffect(() => {
    const c = canvas.current;
    const gl = c?.getContext('webgl', { premultipliedAlpha: true, alpha: true, antialias: true });
    const u = gl && program(gl);
    if (!u) return undefined;
    let frame;
    const loop = () => {
      draw(gl, u, c, { mood, moving, comet, size });
      if (moving) frame = requestAnimationFrame(loop);
    };
    loop();
    return () => cancelAnimationFrame(frame);
  }, [mood, moving, comet, size]);

  return <canvas ref={canvas} aria-hidden="true" style={{ width: size, height: size, flex: 'none', display: 'block' }} />;
}

/** The small face next to each answer: the same pill eyes, leaning in like a smile, as a light drawing (no WebGL). */
export function MascotteAvatar({ size = 30 }) {
  const eye = (x, angle) => (
    <g transform={`rotate(${angle} ${x} 15)`}>
      <rect x={x - 3} y="8" width="6" height="14" rx="3" fill="none" stroke="#0088ff" strokeWidth="1.6" />
      <path d={`M${x - 3} 15 V11 a3 3 0 0 1 6 0 V15 Z`} fill="#0088ff" />
    </g>
  );
  return (
    <svg width={size} height={size} viewBox="0 0 30 30" aria-hidden="true" style={{ flex: 'none' }}>
      <circle cx="15" cy="15" r="14.5" fill="#fff" stroke="rgba(60,60,67,0.12)" />
      {eye(10.5, -18)}
      {eye(19.5, 18)}
    </svg>
  );
}
