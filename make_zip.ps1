# Reconstructs the full repo locally and creates milkyway-explorer.zip
# Usage: save as make-zip.ps1, then in PowerShell:
#   Set-ExecutionPolicy Bypass -Scope Process
#   ./make-zip.ps1

$ErrorActionPreference = 'Stop'
$Root = 'milkyway-explorer'

function Write-File($Path, $Content) {
  $dir = Split-Path -Parent $Path
  if (!(Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $Content | Set-Content -Path $Path -Encoding UTF8
}

if (Test-Path $Root) { Remove-Item -Recurse -Force $Root }

# Create directories
$dirs = @(
  "$Root/apps/milkyway-app/app/api/health",
  "$Root/apps/milkyway-app/app/api/object/[id]",
  "$Root/apps/milkyway-app/app/api/search",
  "$Root/apps/milkyway-app/app/api/tiles/[...oct]",
  "$Root/apps/milkyway-app/app",
  "$Root/apps/milkyway-app/components/effects",
  "$Root/apps/milkyway-app/components/controls",
  "$Root/apps/milkyway-app/components",
  "$Root/apps/milkyway-app/lib",
  "$Root/db/migrations",
  "$Root/db/seed",
  "$Root/data"
)
$dirs | ForEach-Object { New-Item -ItemType Directory -Path $_ -Force | Out-Null }

# Files
Write-File "$Root/apps/milkyway-app/package.json" @'
{
  "name": "milkyway-app",
  "private": true,
  "version": "1.0.0",
  "engines": { "node": ">=20" },
  "scripts": { "dev": "next dev", "build": "next build", "start": "next start" },
  "dependencies": {
    "@react-three/drei": "^9.121.0",
    "@react-three/fiber": "^9.0.0",
    "@react-three/postprocessing": "^2.16.3",
    "@tanstack/react-query": "^5.56.0",
    "next": "15.5.0",
    "pg": "^8.12.0",
    "postprocessing": "^6.36.7",
    "react": "19.1.0",
    "react-dom": "19.1.0",
    "three": "0.180.0",
    "zustand": "^4.5.0"
  },
  "devDependencies": { "@types/node": "^20.14.10", "typescript": "^5.6.2" }
}
'@

Write-File "$Root/apps/milkyway-app/next.config.ts" @'
import type { NextConfig } from 'next'
const config: NextConfig = { reactStrictMode: true, eslint: { ignoreDuringBuilds: true }, experimental: { reactCompiler: true } }
export default config
'@

Write-File "$Root/apps/milkyway-app/tsconfig.json" @'
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["ES2022", "DOM", "DOM.Iterable"],
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "jsx": "preserve",
    "strict": true,
    "noEmit": true,
    "allowJs": false,
    "resolveJsonModule": true,
    "types": ["node"],
    "baseUrl": ".",
    "paths": { "@/*": ["*"] }
  },
  "include": ["app", "components", "lib"]
}
'@

Write-File "$Root/apps/milkyway-app/app/layout.tsx" @'
export const metadata = { title: 'Milky Way Explorer', description: 'Fly the galaxy.' }
export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en"><body>{children}</body></html>
  )
}
'@

Write-File "$Root/apps/milkyway-app/app/globals.css" @'
html, body { height: 100%; margin: 0; background: #0B1020; color: #E6F1FF; font-family: Inter, ui-sans-serif, system-ui; }
* { box-sizing: border-box; }
.btn { background:#0C1C2E; border:1px solid #16324A; color:#E6F1FF; padding:8px 12px; border-radius:12px; }
.panel { position:absolute; top:16px; left:16px; padding:12px; background:rgba(6,12,24,0.65); backdrop-filter: blur(6px); border:1px solid #16324A; border-radius:16px; }
.search { width:260px; padding:10px 12px; border-radius:12px; border:1px solid #16324A; background:#0C1C2E; color:#E6F1FF; }
'@

Write-File "$Root/apps/milkyway-app/app/page.tsx" @'
'use client'
import { Canvas } from '@react-three/fiber'
import { OrbitControls, StatsGl } from '@react-three/drei'
import StarTiles from '@/components/StarTiles'
import StarField from '@/components/StarField'
import BloomEffects from '@/components/effects/BloomEffects'
import FreeFlyControls from '@/components/controls/FreeFlyControls'
import HUD from '@/components/HUD'
import { useEffect, useState } from 'react'

const BASE = process.env.NEXT_PUBLIC_TILES_BASE

export default function Page(){
  const [freefly, setFreefly] = useState(false)
  useEffect(()=>{
    const h = (e:any)=> setFreefly(!!e.detail)
    document.addEventListener('mwe_freefly', h as any)
    return ()=> document.removeEventListener('mwe_freefly', h as any)
  },[])
  return (
    <div style={{width:'100vw', height:'100vh'}}>
      <Canvas gl={{ antialias: true }} camera={{ position: [0, 0, 120], fov: 60 }}>
        <color attach="background" args={["#0B1020"]} />
        <ambientLight intensity={0.2} />
        {BASE ? <StarTiles base={BASE!} /> : <StarField count={120_000} spread={500} />}
        <BloomEffects />
        {freefly ? <FreeFlyControls /> : <OrbitControls enablePan enableRotate enableZoom />}
        <StatsGl />
      </Canvas>
      <HUD />
    </div>
  )
}
'@

Write-File "$Root/apps/milkyway-app/components/StarField.tsx" @'
import * as THREE from 'three'
import { useMemo, useRef } from 'react'
import { Points, useFrame } from '@react-three/fiber'
export default function StarField({ count = 100_000, spread = 400 }:{ count?: number; spread?: number }){
  const positions = useMemo(() => {
    const arr = new Float32Array(count * 3)
    for (let i = 0; i < count; i++) {
      const r = Math.cbrt(Math.random()) * spread
      const theta = Math.random() * Math.PI * 2
      const z = (Math.random() - 0.5) * (spread * 0.12)
      const x = Math.cos(theta) * r
      const y = Math.sin(theta) * r
      const idx = i * 3
      arr[idx] = x; arr[idx+1] = z; arr[idx+2] = y
    }
    return arr
  }, [count, spread])
  const colors = useMemo(() => {
    const c = new Float32Array(count * 3)
    for (let i = 0; i < count; i++) {
      const t = Math.random()
      const r = 0.7 + 0.3 * t
      const g = 0.8 + 0.2 * (1 - Math.abs(0.5 - t) * 2)
      const b = 0.9 + 0.1 * (1 - t)
      const idx = i * 3
      c[idx] = r; c[idx+1] = g; c[idx+2] = b
    }
    return c
  }, [count])
  const material = useRef<THREE.PointsMaterial>(null)
  useFrame((_s, delta) => { if (material.current) material.current.size = THREE.MathUtils.lerp(material.current.size, 1.6, 1 - Math.pow(0.0001, delta)) })
  return (
    <Points positions={positions}>
      {/* @ts-ignore */}
      <pointsMaterial ref={material} size={1.6} sizeAttenuation vertexColors transparent opacity={0.95} depthWrite={false} />
      <bufferAttribute attach="attributes-color" args={[colors, 3]} />
    </Points>
  )
}
'@

Write-File "$Root/apps/milkyway-app/components/StarTiles.tsx" @'
"use client"
import * as THREE from 'three'
import { useEffect, useMemo, useRef, useState } from 'react'
import { Points, useFrame } from '@react-three/fiber'
async function loadBin(url: string){
  const res = await fetch(url, { cache: 'force-cache' })
  if (!res.ok) throw new Error('tile fetch failed')
  const buf = await res.arrayBuffer()
  const dv = new DataView(buf)
  let off = 0
  const n = Math.floor(buf.byteLength / 22)
  const pos = new Float32Array(n * 3)
  const col = new Float32Array(n * 3)
  for (let i=0;i<n;i++){
    const x = dv.getFloat32(off, true); off+=4
    const y = dv.getFloat32(off, true); off+=4
    const z = dv.getFloat32(off, true); off+=4
    dv.getFloat32(off, true); off+=4 // absMag
    dv.getUint32(off, true); off+=4 // id
    const color = dv.getUint32(off, true); off+=4
    dv.getUint16(off, true); off+=2 // lod
    const j = i*3
    pos[j]=x; pos[j+1]=y; pos[j+2]=z
    const r = ((color>>16)&255)/255
    const g = ((color>>8)&255)/255
    const b = (color&255)/255
    col[j]=r; col[j+1]=g; col[j+2]=b
  }
  return { pos, col }
}
export default function StarTiles({ base, root='root.bin' }:{ base: string; root?: string }){
  const [data, setData] = useState<{pos:Float32Array; col:Float32Array}|null>(null)
  const mat = useRef<THREE.PointsMaterial>(null)
  useEffect(()=>{ (async()=> setData(await loadBin(`${base}/${root}`)))().catch(console.error) },[base, root])
  useFrame((_s, dt)=>{ if (mat.current) mat.current.size = THREE.MathUtils.lerp(mat.current.size, 1.6, 1 - Math.pow(0.0001, dt)) })
  const geom = useMemo(()=>{
    if (!data) return null
    const g = new THREE.BufferGeometry()
    g.setAttribute('position', new THREE.BufferAttribute(data.pos, 3))
    g.setAttribute('color', new THREE.BufferAttribute(data.col, 3))
    return g
  },[data])
  if (!geom) return null
  return (
    <Points geometry={geom}>
      {/* @ts-ignore */}
      <pointsMaterial ref={mat} size={1.6} sizeAttenuation vertexColors transparent opacity={0.95} depthWrite={false} />
    </Points>
  )
}
'@

Write-File "$Root/apps/milkyway-app/components/controls/FreeFlyControls.tsx" @'
"use client"
import { useEffect, useRef } from 'react'
import { useFrame, useThree } from '@react-three/fiber'
import * as THREE from 'three'
export default function FreeFlyControls(){
  const { camera } = useThree()
  const vel = useRef(new THREE.Vector3())
  const dir = useRef(new THREE.Vector3())
  const keys = useRef<Record<string, boolean>>({})
  useEffect(()=>{
    const dn = (e: KeyboardEvent)=>{ keys.current[e.code]=true }
    const up = (e: KeyboardEvent)=>{ keys.current[e.code]=false }
    window.addEventListener('keydown', dn); window.addEventListener('keyup', up)
    return ()=>{ window.removeEventListener('keydown', dn); window.removeEventListener('keyup', up) }
  }, [])
  useFrame((_s, dt)=>{
    const k = keys.current
    const base = (k.ShiftLeft||k.ShiftRight) ? 80 : 25
    const acc = base
    dir.current.set(0,0,0)
    const forward = new THREE.Vector3()
    camera.getWorldDirection(forward); forward.y = 0; forward.normalize()
    const right = new THREE.Vector3().crossVectors(forward, new THREE.Vector3(0,1,0)).multiplyScalar(-1)
    if (k.KeyW) dir.current.add(forward)
    if (k.KeyS) dir.current.addScaledVector(forward, -1)
    if (k.KeyA) dir.current.addScaledVector(right, -1)
    if (k.KeyD) dir.current.add(right)
    if (k.KeyQ) dir.current.y -= 1
    if (k.KeyE) dir.current.y += 1
    if (dir.current.lengthSq()>0) dir.current.normalize()
    vel.current.addScaledVector(dir.current, acc*dt)
    vel.current.multiplyScalar(Math.pow(0.9, dt*60))
    camera.position.addScaledVector(vel.current, dt)
  })
  return null
}
'@

Write-File "$Root/apps/milkyway-app/components/effects/BloomEffects.tsx" @'
import { EffectComposer, Bloom, ToneMapping } from '@react-three/postprocessing'
import { BlendFunction } from 'postprocessing'
import { useEffect, useState } from 'react'
export default function BloomEffects(){
  const [enabled, setEnabled] = useState(true)
  useEffect(()=>{
    const h = (e: any)=> setEnabled(!!e.detail)
    document.addEventListener('mwe_bloom', h as any)
    return ()=> document.removeEventListener('mwe_bloom', h as any)
  },[])
  if (!enabled) return null
  return (
    <EffectComposer>
      <ToneMapping adaptive middleGrey={0.4} maxLuminance={16} averageLuminance={1.0} />
      <Bloom intensity={0.35} mipmapBlur luminanceThreshold={0.8} luminanceSmoothing={0.2} blendFunction={BlendFunction.SCREEN} />
    </EffectComposer>
  )
}
'@

Write-File "$Root/apps/milkyway-app/components/HUD.tsx" @'
import { useState } from 'react'
export default function HUD(){
  const [q, setQ] = useState('')
  const [freefly, setFreefly] = useState(false)
  const [bloom, setBloom] = useState(true)
  const search = async () => {
    if (!q.trim()) return
    const res = await fetch(`/api/search?q=${encodeURIComponent(q)}`)
    const data = await res.json().catch(()=>({ results:[] }))
    alert(JSON.stringify(data.results?.slice(0,5) ?? [], null, 2))
  }
  return (
    <div className="panel">
      <div style={{ display:'flex', gap:8, alignItems:'center'}}>
        <input className="search" placeholder="Search star (e.g., Vega)..." value={q} onChange={e=>setQ(e.target.value)} onKeyDown={e=>e.key==='Enter'&&search()} />
        <button className="btn" onClick={search}>Search</button>
        <label style={{marginLeft:8}}><input type="checkbox" checked={freefly} onChange={e=>{ setFreefly(e.target.checked); document.dispatchEvent(new CustomEvent('mwe_freefly', { detail: e.target.checked })) }} /> Free‑fly</label>
        <label><input type="checkbox" checked={bloom} onChange={e=>{ setBloom(e.target.checked); document.dispatchEvent(new CustomEvent('mwe_bloom', { detail: e.target.checked })) }} /> Bloom</label>
      </div>
    </div>
  )
}
'@

# lib
Write-File "$Root/apps/milkyway-app/lib/tiles.ts" @'
export const TILES_BASE = process.env.NEXT_PUBLIC_TILES_BASE || ''
export type TileManifest = { version: string; octree: { depth:number; root:string }; }
export async function getManifest(): Promise<TileManifest | null> {
  if (!TILES_BASE) return null
  try { const res = await fetch(`${TILES_BASE}/manifest.json`, { cache: 'force-cache' }); if (!res.ok) return null; return res.json() } catch { return null }
}
'@

Write-File "$Root/apps/milkyway-app/lib/camera.ts" @'
export function damp(current: number, target: number, lambda: number, dt: number){
  return current + (target - current) * (1 - Math.exp(-lambda * dt))
}
'@

Write-File "$Root/apps/milkyway-app/lib/color.ts" @'
export function kelvinToRGB(k: number){
  const t = (k - 1000) / (10000 - 1000)
  const r = 0.7 + 0.3 * t
  const g = 0.8 + 0.2 * (1 - Math.abs(0.5 - t) * 2)
  const b = 0.9 + 0.1 * (1 - t)
  return [r,g,b]
}
'@

Write-File "$Root/apps/milkyway-app/lib/db.ts" @'
import { Pool } from 'pg'
function buildConnectionString(){
  if (process.env.DATABASE_URL) return process.env.DATABASE_URL
  const host = process.env.PGHOST
  const db   = process.env.PGDATABASE
  const user = process.env.PGUSER
  const pass = process.env.PGPASSWORD
  const port = process.env.PGPORT || '5432'
  if (host && db && user && pass) return `postgresql://${encodeURIComponent(user)}:${encodeURIComponent(pass)}@${host}:${port}/${db}?sslmode=require`
  return ''
}
const connectionString = buildConnectionString()
export const pool = new Pool({ connectionString: connectionString || undefined, ssl: { rejectUnauthorized: false } })
export async function dbHealth(){ try { const r = await pool.query('select 1 as ok'); return r.rows[0]?.ok === 1 } catch { return false } }
'@

# API routes
Write-File "$Root/apps/milkyway-app/app/api/health/route.ts" @'
import { NextResponse } from 'next/server'
import { dbHealth } from '@/lib/db'
export async function GET(){ const db = await dbHealth(); return NextResponse.json({ ok: true, db, time: new Date().toISOString() }) }
'@

Write-File "$Root/apps/milkyway-app/app/api/search/route.ts" @'
import { NextRequest, NextResponse } from 'next/server'
import { pool } from '@/lib/db'
const ACS_ENDPOINT = process.env.ACS_ENDPOINT
const ACS_API_KEY  = process.env.ACS_API_KEY
const ACS_INDEX    = process.env.ACS_INDEX || 'stars'
export async function GET(req: NextRequest){
  const q = req.nextUrl.searchParams.get('q') || ''
  if (!q) return NextResponse.json({ results: [] })
  if (!ACS_ENDPOINT || !ACS_API_KEY) {
    const client = await pool.connect()
    try {
      const like = `%${q.toLowerCase()}%`
      const sql = `select s.id, coalesce(s.iau_name, concat('HIP ', s.hip_id)) as name, s.distance_pc from star s left join alias a on a.star_id = s.id where lower(s.iau_name) like $1 or lower(a.label) like $1 group by s.id order by s.app_mag nulls last limit 10`
      const { rows } = await client.query(sql, [like])
      const results = rows.map((r:any)=>({ id: r.id, name: r.name, type:'star', distance_ly: r.distance_pc ? r.distance_pc*3.26156 : null }))
      return NextResponse.json({ results })
    } finally { client.release() }
  }
  const url = new URL(`${ACS_ENDPOINT}/indexes/${ACS_INDEX}/docs/suggest?api-version=2023-11-01`)
  url.searchParams.set('suggesterName','sg'); url.searchParams.set('search', q); url.searchParams.set('$top','10'); url.searchParams.set('fuzzy','true')
  const res = await fetch(url, { headers: { 'api-key': ACS_API_KEY } }); const data = await res.json()
  const results = (data.value || []).map((v:any)=>({ id:v.id, name:v.name, type:'star', distance_ly:v.distance_ly }))
  return NextResponse.json({ results })
}
'@

Write-File "$Root/apps/milkyway-app/app/api/object/[id]/route.ts" @'
import { NextResponse } from 'next/server'
import { pool } from '@/lib/db'
function parseSelector(id: string){
  const lower = id.toLowerCase()
  if (lower.startsWith('gaia:')) return { field: 'gaia_source_id', value: lower.slice(5) }
  if (lower.startsWith('hip:')) return { field: 'hip_id', value: parseInt(lower.slice(4), 10) }
  if (lower.startsWith('name:')) return { field: 'name', value: lower.slice(5) }
  if (/^\d+$/.test(lower)) return { field: 'id', value: parseInt(lower, 10) }
  return { field: 'name', value: lower }
}
export async function GET(_: Request, { params }: { params: { id: string }}){
  const sel = parseSelector(params.id)
  const client = await pool.connect()
  try {
    let where = ''; let val: any = sel.value
    if (sel.field === 'name') { where = '(lower(s.iau_name) = $1 OR exists (select 1 from alias a where a.star_id = s.id and lower(a.label) = $1))' } else { where = `s.${sel.field} = $1` }
    const sql = `select s.id, s.iau_name, s.gaia_source_id, s.hip_id, s.hd_id, s.ra_deg, s.dec_deg, s.distance_pc, s.abs_mag, s.app_mag, s.bp_rp, s.teff_k, s.spectral_class, s.x_pc, s.y_pc, s.z_pc, coalesce((select count(1) from exoplanet e where e.host_star_id = s.id),0) as planet_count from star s where ${where} limit 1`
    const { rows } = await client.query(sql, [val])
    if (rows.length === 0) return NextResponse.json({ error: 'not_found' }, { status: 404 })
    const r = rows[0]
    return NextResponse.json({ id: r.id, name: r.iau_name || (r.hip_id ? `HIP ${r.hip_id}` : null), catalogs: { gaia: r.gaia_source_id, hip: r.hip_id, hd: r.hd_id }, spectral: r.spectral_class, bp_rp: r.bp_rp, teff_k: r.teff_k, magnitude: { abs: r.abs_mag, app: r.app_mag }, distance: { pc: r.distance_pc, ly: r.distance_pc ? r.distance_pc * 3.26156 : null }, position_pc: { x: r.x_pc, y: r.y_pc, z: r.z_pc }, planetCount: r.planet_count })
  } catch (e:any) { console.error(e); return NextResponse.json({ error: 'server_error' }, { status: 500 }) } finally { client.release() }
}
'@

Write-File "$Root/apps/milkyway-app/app/api/tiles/[...oct]/route.ts" @'
import { NextRequest, NextResponse } from 'next/server'
const BASE = process.env.NEXT_PUBLIC_TILES_BASE
export async function GET(_req: NextRequest, { params }: { params: { oct: string[] } }){
  if (!BASE) return NextResponse.json({ error: 'TILES_BASE not configured' }, { status: 501 })
  const path = params.oct.join('/')
  const redirect = `${BASE}/${path}`
  return NextResponse.redirect(redirect, 302)
}
'@

# DB SQL
Write-File "$Root/db/migrations/001_schema.sql" @'
create extension if not exists pg_trgm;
create table if not exists star ( id bigserial primary key, gaia_source_id bigint, hip_id int, hd_id int, iau_name text, ra_deg double precision not null, dec_deg double precision not null, parallax_mas double precision, distance_pc double precision, abs_mag double precision, app_mag double precision, bp_rp double precision, teff_k double precision, spectral_class text, pmra_masyr double precision, pmdec_masyr double precision, rv_kms double precision, x_pc double precision, y_pc double precision, z_pc double precision, healpix_nside int, healpix_index bigint, oct_key text, color_rgb int );
create index if not exists star_name_trgm on star using gin (iau_name gin_trgm_ops);
create index if not exists star_gaia on star(gaia_source_id);
create index if not exists star_hip on star(hip_id);
create index if not exists star_healpix on star(healpix_index);
create index if not exists star_oct on star(oct_key);
create table if not exists exoplanet ( id bigserial primary key, host_star_id bigint references star(id) on delete cascade, pl_name text not null, discovery_method text, disc_year int, orbit_a_au double precision, orbit_ecc double precision, mass_me double precision, radius_re double precision, teq_k double precision );
create index if not exists exo_host on exoplanet(host_star_id);
create table if not exists alias ( id bigserial primary key, star_id bigint references star(id) on delete cascade, label text not null );
create index if not exists alias_label_trgm on alias using gin (label gin_trgm_ops);
'@

Write-File "$Root/db/seed/000_demo.sql" @'
insert into star (iau_name, hip_id, ra_deg, dec_deg, distance_pc, abs_mag, app_mag, spectral_class, bp_rp, teff_k, x_pc,y_pc,z_pc) values ('Vega', 91262, 279.23473479, 38.78368896, 7.68, 0.58, 0.03, 'A0V', 0.0, 9600, 0,0,0) ON CONFLICT DO NOTHING;
insert into alias (star_id, label) select id, 'Alpha Lyrae' from star where iau_name='Vega' ON CONFLICT DO NOTHING;
insert into star (iau_name, hip_id, ra_deg, dec_deg, distance_pc, abs_mag, app_mag, spectral_class, bp_rp, teff_k, x_pc,y_pc,z_pc) values ('Sirius', 32349, 101.28715533, -16.71611586, 2.64, 1.45, -1.46, 'A1V', 0.0, 9900, 0,0,0) ON CONFLICT DO NOTHING;
insert into alias (star_id, label) select id, 'Alpha Canis Majoris' from star where iau_name='Sirius' ON CONFLICT DO NOTHING;
'@

# Data / ETL demo
Write-File "$Root/data/requirements.txt" @'
pandas==2.2.2
astropy==6.0.1
numpy==1.26.4
pyarrow==16.1.0
healpy==1.17.3
'@

Write-File "$Root/data/Dockerfile" @'
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt ./
RUN pip install -r requirements.txt
COPY etl.py ./
CMD ["python", "etl.py"]
'@

Write-File "$Root/data/etl.py" @'
import os, json, struct, random
from math import cos, sin, pi
OUT_DIR = os.environ.get('OUT_DIR', '/app/out')
COUNT = int(os.environ.get('COUNT', '100000'))
SPREAD = float(os.environ.get('SPREAD', '500'))
os.makedirs(OUT_DIR, exist_ok=True)
bin_path = os.path.join(OUT_DIR, 'root.bin')
with open(bin_path, 'wb') as f:
    for _ in range(COUNT):
        r = random.random() ** (1/3) * SPREAD
        th = random.random() * 2*pi
        z = (random.random() - 0.5) * (SPREAD*0.12)
        x = cos(th)*r
        y = sin(th)*r
        abs_mag = random.uniform(-1.0, 10.0)
        color = (int(0x70 + random.randint(0,80))<<16) | (int(0x80 + random.randint(0,51))<<8) | int(0x90 + random.randint(0,25))
        star_id = random.randint(1, 2**31-1)
        lod = 2
        f.write(struct.pack('<fff f I I H', x, z, y, abs_mag, star_id, color, lod))
manifest = { 'version': 'v1', 'octree': { 'depth': 1, 'root': 'root.bin' }, 'count': COUNT }
with open(os.path.join(OUT_DIR, 'manifest.json'), 'w') as mf:
    json.dump(manifest, mf)
print(f"Wrote demo tiles to {OUT_DIR} (count={COUNT})")
'@

# Pipeline YAML
Write-File "$Root/azure-pipelines.yml" @'
trigger:
  branches:
    include: [ main ]
pool: { vmImage: 'ubuntu-latest' }
variables:
  NODE_VERSION: '20.x'
  WEBAPP_NAME: '$(AZURE_WEBAPP_NAME)'
  SERVICE_CONNECTION: '$(AZURE_SERVICE_CONNECTION)'
  APP_PATH: 'apps/milkyway-app'
stages:
- stage: Build
  jobs:
  - job: Build
    steps:
    - task: NodeTool@0
      inputs: { versionSpec: '$(NODE_VERSION)' }
    - script: |
        cd $(APP_PATH)
        npm ci
        npm run build
      displayName: Build Next.js
    - task: ArchiveFiles@2
      inputs:
        rootFolderOrFile: '$(APP_PATH)'
        includeRootFolder: false
        archiveType: zip
        archiveFile: '$(Build.ArtifactStagingDirectory)/app.zip'
    - task: PublishBuildArtifacts@1
      inputs: { PathtoPublish: '$(Build.ArtifactStagingDirectory)/app.zip', ArtifactName: 'drop' }
- stage: Deploy
  dependsOn: Build
  jobs:
  - deployment: Web
    environment: 'prod'
    strategy:
      runOnce:
        deploy:
          steps:
          - download: current
            artifact: drop
          - task: AzureWebApp@1
            inputs:
              azureSubscription: '$(SERVICE_CONNECTION)'
              appName: '$(WEBAPP_NAME)'
              package: '$(Pipeline.Workspace)/drop/app.zip'
              appSettings: |
                -PORT 8080
                -NEXT_PUBLIC_TILES_BASE $(NEXT_PUBLIC_TILES_BASE)
                -ACS_ENDPOINT $(ACS_ENDPOINT)
                -ACS_API_KEY $(ACS_API_KEY)
                -ACS_INDEX stars
                -DATABASE_URL $(DATABASE_URL)
'@

# README
Write-File "$Root/README.md" @'
# Milky Way Explorer — Azure Full‑Stack

## Build demo tiles & upload
See `data/etl.py` to generate `tiles/v1`, then upload to Azure Blob so `NEXT_PUBLIC_TILES_BASE` points to `https://<storage>.blob.core.windows.net/tiles/v1`.

## PostgreSQL schema + seed
Run `db/migrations/001_schema.sql` and `db/seed/000_demo.sql`. Set `DATABASE_URL`.

## App settings
- `PORT=8080`
- `NEXT_PUBLIC_TILES_BASE=...`
- Optional: `ACS_ENDPOINT`, `ACS_API_KEY`, `ACS_INDEX=stars`
- `DATABASE_URL=postgresql://...`

## Pipeline
Use `azure-pipelines.yml` with variables: `AZURE_SERVICE_CONNECTION`, `AZURE_WEBAPP_NAME`, `NEXT_PUBLIC_TILES_BASE`, `ACS_ENDPOINT` (opt), `ACS_API_KEY` (opt), `DATABASE_URL`.

## Local dev
```
cd apps/milkyway-app
npm i
npm run dev
```
'@

# Zip it
if (Get-Command Compress-Archive -ErrorAction SilentlyContinue) {
  if (Test-Path "$Root.zip") { Remove-Item "$Root.zip" -Force }
  Compress-Archive -Path "$Root/*" -DestinationPath "$Root.zip" -Force
  Write-Host "Created $Root.zip"
} else {
  Write-Host "Compress-Archive not available. Repo created at $Root/"
}
