// Calm visuals in WebGL, ported from the iPhone app's Metal shaders (Calma.metal):
// the aurora behind every screen, and Tappa's face: two pill-inspired eyes (top half filled, bottom half outlined)
// with a comet of light circling them. One clock and one breath (4 s in, 6 s out) for everything.
// With «prefers-reduced-motion», everything is drawn once and stays still.

export const fermo = matchMedia("(prefers-reduced-motion: reduce)").matches;
const inizio = performance.now();
export const tempo = () => fermo ? 2 : ((performance.now() - inizio) / 1000) % 10000;
export function respiro(t) {
  const p = t % 10, m = (x) => 0.5 - 0.5 * Math.cos(Math.PI * x);
  return p < 4 ? m(p / 4) : 1 - m((p - 4) / 6);
}
export const staInspirando = (t) => t % 10 < 4;

const comune = `
precision highp float;
float hash21(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y); }
float noise(vec2 p){ vec2 i=floor(p), f=fract(p); vec2 u=f*f*(3.0-2.0*f);
  return mix(mix(hash21(i),hash21(i+vec2(1,0)),u.x), mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),u.x), u.y); }
float fbm(vec2 p){ float v=0.0, a=0.5; for(int i=0;i<4;i++){ v+=a*noise(p); p*=2.02; a*=0.5; } return v; }
float sdRoundBox(vec2 p, vec2 b, float r){ vec2 q=abs(p)-b+r; return length(max(q,0.0))+min(max(q.x,q.y),0.0)-r; }
float fill(float d, float aa){ return 1.0-smoothstep(-aa,aa,d); }
vec4 over(vec4 dst, vec3 c, float a){ float oa=a+dst.a*(1.0-a); vec3 oc=(c*a+dst.rgb*dst.a*(1.0-a))/max(oa,1e-4); return vec4(oc,oa); }
`;
const vertice = `attribute vec2 p; void main(){ gl_Position = vec4(p,0.0,1.0); }`;

const auroraFS = comune + `
uniform vec2 uRes; uniform float uT; uniform float uB;
void main(){
  vec2 pos = vec2(gl_FragCoord.x, uRes.y - gl_FragCoord.y);
  vec2 uv = pos / uRes; float t = uT*0.035; vec2 q = vec2(uv.x*1.4, uv.y);
  float m = fbm(q*1.6+vec2(t,-t*0.6))*0.65 + 0.35*fbm(q*3.1-vec2(t*0.7,t*0.4)+7.0);
  vec3 c1=vec3(0.80,0.92,0.98), c2=vec3(0.84,0.96,0.90), c3=vec3(0.58,0.88,0.86);
  vec3 col = mix(c1,c2,smoothstep(0.25,0.70,m)); col = mix(col,c3,smoothstep(0.55,0.92,m)*0.6);
  for(int i=0;i<2;i++){ float fi=float(i);
    vec2 c = vec2(0.5+0.35*sin(t*(1.3+fi)+fi*2.1), 0.35+0.30*cos(t*(1.1+0.4*fi)+fi));
    float d = distance(uv,c); col = mix(col, vec3(1.0), exp(-d*d*18.0)*0.22); }
  float d = distance(uv, vec2(0.5,0.40));
  col = mix(col, vec3(1.0), exp(-d*d*(6.5-3.0*uB))*(0.16+0.20*uB));
  col *= 1.0-0.06*pow(distance(uv,vec2(0.5,0.45)),2.0);
  col += (hash21(pos+fract(uT))-0.5)*0.010;
  gl_FragColor = vec4(col,1.0);
}`;

const voltoFS = comune + `
uniform vec2 uRes; uniform float uT; uniform float uB; uniform vec2 uGuarda; uniform float uUmore; uniform float uMoto; uniform float uCometa;
float apertura(float t){ float seg=floor(t/4.6); float r=hash21(vec2(seg,7.0)); float q=seg*4.6+0.8+r*3.0; float dt=t-q;
  float c=smoothstep(0.0,0.07,dt)*(1.0-smoothstep(0.09,0.2,dt));
  if(r>0.72){ float d2=dt-0.32; c=max(c, smoothstep(0.0,0.07,d2)*(1.0-smoothstep(0.09,0.2,d2))); } return 1.0-0.9*c; }
void main(){
  vec2 pos = vec2(gl_FragCoord.x, uRes.y - gl_FragCoord.y);
  float s = min(uRes.x,uRes.y);
  vec2 p = (pos - uRes*0.5)/(s*0.5); p.y = -p.y;
  float t = uT*uMoto + 2.0;
  vec4 out4 = vec4(0.0);
  // the comet circling the face
  if (uCometa > 0.5) {
    float r = length(p), a = atan(p.y,p.x); float omega = 6.2831853/16.0; float th = omega*t; float R = 0.62+0.02*uB;
    vec3 bianco=vec3(1.0), oro=vec3(1.0,0.80,0.42), tur=vec3(0.22,0.80,0.78), az=vec3(0.42,0.70,0.98);
    vec3 luce=vec3(0.0); float peso=0.0;
    float viso=(1.0-smoothstep(R-0.30,R+0.02,r))*(0.22+0.10*uB); luce+=mix(bianco,tur,0.15)*viso; peso+=viso;
    float delta=mod(th-a+6.2831853*8.0,6.2831853);
    if(delta<3.6){ float largo=0.016+0.035*min(delta,2.0); float coda=exp(-delta*1.5)*exp(-pow((r-R)/largo,2.0))*(0.85+0.15*uB);
      vec3 c=mix(mix(bianco,oro,smoothstep(0.0,0.35,delta)), mix(tur,az,smoothstep(1.0,2.6,delta)), smoothstep(0.3,1.3,delta)); luce+=c*coda; peso+=coda; }
    vec2 testa=R*vec2(cos(th),sin(th)); float d2=dot(p-testa,p-testa);
    float nuc=exp(-d2/0.0018)*(1.1+0.3*uB), al=exp(-d2/0.020)*0.45; luce+=mix(bianco,oro,0.25)*nuc+tur*al; peso+=nuc+al;
    for(int k=0;k<30;k++){ float fk=float(k); float h=hash21(vec2(fk,11.0)); float vita=2.4+1.8*h; float l=fract(t/vita+h);
      float nascita=t-l*vita; float ang=omega*nascita-0.12-0.30*h-l*(0.20+0.15*h);
      float dist=R+0.01+l*(0.14+0.16*h)*(h>0.85?-0.6:1.0); vec2 d=p-dist*vec2(cos(ang),sin(ang));
      float sz=0.016*(1.0-0.5*l)*(0.7+0.6*h); float n=exp(-dot(d,d)/(sz*sz));
      float cr=0.5*(exp(-abs(d.x)/(sz*0.30))*exp(-abs(d.y)/(sz*3.2))+exp(-abs(d.y)/(sz*0.30))*exp(-abs(d.x)/(sz*3.2)));
      float I=(n+cr*0.55)*pow(1.0-l,1.7)*(0.7+0.3*sin(t*2.6+fk*1.7));
      vec3 c = h<0.34?oro:(h<0.67?tur:bianco); luce+=c*I; peso+=I; }
    float A=clamp(peso,0.0,1.0)*(1.0-smoothstep(0.94,1.0,r)); out4 = vec4(luce/max(peso,1e-4), A);
  }
  // the eyes, inspired by a pill: top half filled, bottom half outlined (smaller box inside the face)
  float scala = uCometa > 0.5 ? 0.36 : 0.85;   // small avatars have no comet: the eyes fill the face
  vec2 e = p / scala;
  float aa = 2.4/(s*0.5*scala);
  float aperto = uMoto>0.5 ? apertura(t) : 1.0;
  vec2 sposta = vec2(uGuarda.x*0.30, -uGuarda.y*0.22) + vec2(0.05*sin(t*0.27), 0.035*sin(t*0.19+2.0))*uMoto;
  if(uUmore>1.5){ sposta += vec2(0.14,0.12); aperto = mix(1.0,aperto,0.5); }
  float felice = (uUmore>0.5 && uUmore<1.5) ? 1.0 : 0.0;
  vec3 sopra = vec3(0.05,0.49,0.40);
  for(int i=0;i<2;i++){ float fi = i==0 ? -1.0 : 1.0;
    vec2 q = e - (vec2(0.62*fi,0.0)+sposta);
    float ang = felice*0.55*fi; vec2 qr = vec2(cos(ang)*q.x - sin(ang)*q.y, sin(ang)*q.x + cos(ang)*q.y);
    float alto = 0.46*aperto*(1.0-0.18*felice); float rag = 0.20*min(1.0,aperto*2.2);
    float d = sdRoundBox(qr, vec2(0.20,alto), rag);
    out4 = over(out4, vec3(1.0), exp(-max(d,0.0)*7.0)*(0.16+0.20*uB));
    float pieno = fill(d,aa)*smoothstep(-aa,aa,qr.y);
    float tr = 0.045; float cont = 1.0-smoothstep(tr-aa,tr+aa,abs(d+tr*0.5));
    out4 = over(out4, sopra, max(pieno,cont));
  }
  gl_FragColor = vec4(out4.rgb*out4.a, out4.a);
}`;

function programma(gl, fs) {
  const sh = (tipo, src) => { const s = gl.createShader(tipo); gl.shaderSource(s, src); gl.compileShader(s);
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s)); return s; };
  const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, vertice)); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, fs)); gl.linkProgram(p);
  const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
  const loc = gl.getAttribLocation(p, "p"); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
  return p;
}

const superfici = new Set();
function nuova(canvas, fs, trasparente) {
  const gl = canvas.getContext("webgl", { premultipliedAlpha: true, alpha: trasparente, antialias: true });
  if (!gl) return null;
  const p = programma(gl, fs); gl.useProgram(p);
  const u = (n) => gl.getUniformLocation(p, n);
  const s = { canvas, gl, u: { res: u("uRes"), t: u("uT"), b: u("uB"), guarda: u("uGuarda"), umore: u("uUmore"), moto: u("uMoto"), cometa: u("uCometa") },
    guarda: [0, 0], verso: [0, 0], umore: 0, cometa: 1 };
  superfici.add(s);
  return s;
}
function disegna(s, t) {
  const { canvas, gl, u } = s;
  if (!canvas.isConnected || canvas.offsetParent === null && canvas.id !== "sfondo") return;
  const dpr = Math.min(devicePixelRatio || 1, 2), w = Math.round(canvas.clientWidth * dpr), h = Math.round(canvas.clientHeight * dpr);
  if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
  gl.viewport(0, 0, w, h);
  gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
  gl.uniform2f(u.res, w, h); gl.uniform1f(u.t, t); gl.uniform1f(u.b, fermo ? 0.5 : respiro(t));
  if (u.guarda) {
    s.guarda[0] += (s.verso[0] - s.guarda[0]) * 0.06; s.guarda[1] += (s.verso[1] - s.guarda[1]) * 0.06;
    gl.uniform2f(u.guarda, s.guarda[0], s.guarda[1]); gl.uniform1f(u.umore, s.umore); gl.uniform1f(u.moto, fermo ? 0 : 1); gl.uniform1f(u.cometa, s.cometa);
  }
  gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
}

/** The aurora behind the whole app. */
export function avviaSfondo(canvas) { nuova(canvas, auroraFS, false); }

/** Tappa's face inside an element: data-volto="calmo|felice|pensa"; data-segui="1" follows the finger. */
export function avviaVolto(el) {
  if (el.querySelector("canvas")) return el._volto;
  const c = document.createElement("canvas"); el.append(c);
  const s = nuova(c, voltoFS, true); if (!s) return null;
  const umori = { calmo: 0, felice: 1, pensa: 2 };
  s.umore = umori[el.dataset.volto] ?? 0;
  s.cometa = el.classList.contains("piccolino") ? 0 : 1;
  el._volto = s;
  if (el.dataset.segui) {
    const segui = (e) => { const x = e.touches ? e.touches[0].clientX : e.clientX, y = e.touches ? e.touches[0].clientY : e.clientY;
      s.verso = [Math.max(-1, Math.min(1, x / innerWidth * 2 - 1)), Math.max(-1, Math.min(1, y / innerHeight * 2 - 1))]; };
    const torna = () => setTimeout(() => { s.verso = [0, 0]; }, 800);
    addEventListener("pointermove", segui, { passive: true }); addEventListener("pointerup", torna); addEventListener("touchend", torna);
  }
  return s;
}
export function umore(el, nome) { if (el._volto) el._volto.umore = { calmo: 0, felice: 1, pensa: 2 }[nome] ?? 0; }

function giro() {
  const t = tempo();
  for (const s of superfici) disegna(s, t);
  if (!fermo) requestAnimationFrame(giro);
}
export function inizia() { requestAnimationFrame(giro); if (fermo) setTimeout(giro, 300); }
export function ridisegna() { if (fermo) giro(); }
