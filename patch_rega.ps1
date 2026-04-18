# Read current file
$html = [System.IO.File]::ReadAllText(
  'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html',
  [System.Text.Encoding]::UTF8)

# ── 1. Replace panel footer (single button → two buttons) ──────────────────
$oldFooter = '<button id="btn-water" onclick="openWaterModal(''single'')">
    <span>??</span> Reguei esta rua!
  </button>'

# Try multiple variants due to encoding
$footerIdx = $html.IndexOf('id="btn-water"')
if ($footerIdx -gt 0) {
  $btnStart = $html.LastIndexOf('<button', $footerIdx)
  $btnEnd   = $html.IndexOf('</button>', $footerIdx) + '</button>'.Length
  $newFooter = '<div id="panel-footer">
    <button class="pfooter-btn pfooter-water" onclick="openWaterModal(''single'',''now'')">&#128167; Reguei agora!</button>
    <button class="pfooter-btn pfooter-edit"  onclick="openWaterModal(''single'',''edit'')">&#9998; Editar data</button>
  </div>'
  $html = $html.Substring(0, $btnStart) + $newFooter + $html.Substring($btnEnd)
  Write-Host "Panel footer replaced."
} else {
  Write-Host "WARNING: btn-water not found"
}

# ── 2. Replace JS script section (keep geojson data + proj4.defs) ──────────
$jsStart = $html.IndexOf('proj4.defs(')
$jsEnd   = $html.IndexOf('</script>', $jsStart)
if ($jsStart -lt 0 -or $jsEnd -lt 0) { Write-Error "JS boundaries not found"; exit 1 }

$newJS = @'
proj4.defs('EPSG:3763',
  '+proj=tmerc +lat_0=39.6682583333333 +lon_0=-8.13310833333333 ' +
  '+k=1 +x_0=0 +y_0=0 +ellps=GRS80 +towgs84=0,0,0,0,0,0,0 +units=m +no_defs');

function toWGS84(x, y) { return proj4('EPSG:3763', 'EPSG:4326', [x, y]); }

function convertGeom(geom) {
  if (geom.type === 'MultiLineString') {
    return { type: 'MultiLineString',
      coordinates: geom.coordinates.map(ring => ring.map(([x,y]) => toWGS84(x,y))) };
  }
  if (geom.type === 'LineString') {
    return { type: 'LineString', coordinates: geom.coordinates.map(([x,y]) => toWGS84(x,y)) };
  }
  return geom;
}

// Config
const ARCGIS_TREES =
  'https://services.arcgis.com/1dSrzEWVQn5kHHyK/arcgis/rest/services/Ambiente_DMEVAE/FeatureServer/0/query' +
  '?outFields=*&where=1%3D1&f=geojson' +
  '&geometry=-9.152%2C38.714%2C-9.117%2C38.747' +
  '&geometryType=esriGeometryEnvelope&inSR=4326&spatialRel=esriSpatialRelIntersects';
const MAX_DAYS = 60;

// State
let streetLayers     = {};   // id -> { layer, data, geomWGS }
let streetWatered    = {};   // id -> Date
let streetTreeMap    = {};   // id -> [tree features] (exclusive nearest assignment)
let treeData         = [];
let treesVisible     = true;
let treeGroup        = null;
let selectedStreetId = null;
let waterModalMode   = 'single'; // 'single' | 'area'
let waterModalEdit   = 'now';    // 'now' | 'edit'
let areaSelectedIds  = new Set();
let drawMode = false, drawPoints = [], drawLayer = null, drawDots = [];

// Map
const map = L.map('map', { zoomControl: false }).setView([38.730, -9.134], 15);
L.tileLayer('https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png', {
  attribution: '\u00a9 OpenStreetMap \u00a9 CartoDB', maxZoom: 19, subdomains: 'abcd',
}).addTo(map);
L.control.zoom({ position: 'bottomright' }).addTo(map);
treeGroup = L.layerGroup().addTo(map);

// Colour helpers
function daysAgo(date) { return Math.round((Date.now() - date.getTime()) / 86400000); }
function dayColor(days) {
  const r = Math.min(days / MAX_DAYS, 1);
  return `hsl(${Math.round(120*(1-r))},75%,42%)`;
}
function dayLabel(days) {
  if (days === 0) return 'Regada hoje';
  if (days === 1) return 'Regada ontem';
  if (days < 7)  return `Regada h\u00e1 ${days} dias`;
  if (days < 30) return `Regada h\u00e1 ${Math.round(days/7)} semana(s)`;
  return `Regada h\u00e1 ${Math.round(days/30)} m\u00eas(es)`;
}
function randomDate() {
  const d = new Date();
  d.setDate(d.getDate() - Math.floor(Math.random() * (MAX_DAYS + 1)));
  return d;
}

// Geometry helpers
function geomToLatLngs(g) {
  if (g.type === 'MultiLineString') return g.coordinates.map(r => r.map(([lon,lat]) => [lat,lon]));
  return [g.coordinates.map(([lon,lat]) => [lat,lon])];
}
function allCoords(g) {
  return g.type === 'MultiLineString' ? g.coordinates.flat() : g.coordinates;
}
function pointInPolygon(lat, lng, poly) {
  let inside = false;
  for (let i=0, j=poly.length-1; i<poly.length; j=i++) {
    const [yi,xi]=poly[i], [yj,xj]=poly[j];
    if (((yi>lat)!==(yj>lat)) && lng<(xj-xi)*(lat-yi)/(yj-yi)+xi) inside=!inside;
  }
  return inside;
}
function streetInPolygon(g) {
  return allCoords(g).some(([lon,lat]) => pointInPolygon(lat, lon, drawPoints));
}

// Street style based on tree assignment + watering
function streetStyle(id) {
  const hasTrees = (streetTreeMap[id]||[]).length > 0;
  if (!hasTrees) return { color:'#b0bec5', weight:1.5, opacity:0.55, dashArray:'4 6' };
  const days = daysAgo(streetWatered[id]);
  return { color: dayColor(days), weight:2.5, opacity:.85, dashArray:null };
}

// Tree assignment: each tree -> nearest street (exclusive)
function distToSeg(px, py, ax, ay, bx, by) {
  const dx=bx-ax, dy=by-ay, len2=dx*dx+dy*dy;
  if (len2===0) return Math.hypot(px-ax, py-ay);
  const t = Math.max(0, Math.min(1, ((px-ax)*dx+(py-ay)*dy)/len2));
  return Math.hypot(px-(ax+t*dx), py-(ay+t*dy));
}
function distTreeToStreet(lon, lat, g) {
  const coords = allCoords(g);
  let min = Infinity;
  for (let i=0; i<coords.length-1; i++) {
    const d = distToSeg(lon, lat, coords[i][0], coords[i][1], coords[i+1][0], coords[i+1][1]);
    if (d < min) min = d;
  }
  return min;
}

function buildTreeAssignment() {
  const ids = Object.keys(streetLayers);
  ids.forEach(id => { streetTreeMap[id] = []; });

  treeData.forEach(tree => {
    if (!tree.geometry?.coordinates) return;
    const [lon, lat] = tree.geometry.coordinates;
    let bestId = null, bestDist = Infinity;
    ids.forEach(id => {
      const d = distTreeToStreet(lon, lat, streetLayers[id].geomWGS);
      if (d < bestDist) { bestDist = d; bestId = id; }
    });
    if (bestId) streetTreeMap[bestId].push(tree);
  });

  // Re-style streets without trees
  ids.forEach(id => {
    if (streetTreeMap[id].length === 0) {
      streetLayers[id].layer.setStyle(streetStyle(id));
    }
  });
}

// Tree species
function getSpeciesName(p) {
  return p.Nome_Comum||p.nome_comum||p.NOME_COMUM||p.Especie||p.especie||p.ESPECIE||p.SPECIES||'Desconhecida';
}
function speciesCount(trees) {
  const c={};
  trees.forEach(t => { const n=getSpeciesName(t.properties); c[n]=(c[n]||0)+1; });
  return Object.entries(c).sort((a,b)=>b[1]-a[1]);
}

// Panel
const panel = document.getElementById('panel');

function openPanel(id) {
  selectedStreetId = id;
  const { data } = streetLayers[id];
  const days  = daysAgo(streetWatered[id]);
  const color = dayColor(days);
  const name  = data.properties.DESIGNACAO || 'Rua sem nome';

  document.getElementById('panel-street-name').textContent = name;
  const badge = document.getElementById('panel-watered-badge');
  badge.textContent = dayLabel(days);
  badge.style.cssText = `background:${color}18;color:${color};border:1px solid ${color}40`;

  const trees   = streetTreeMap[id] || [];
  const species = speciesCount(trees);
  const green   = ['#16a34a','#22c55e','#4ade80','#86efac','#bbf7d0'];

  document.getElementById('panel-body').innerHTML = `
    <div style="margin-bottom:16px">
      <div class="section-title">Rega</div>
      <div class="stat-row">
        <div class="stat-icon">&#128167;</div>
        <div>
          <div class="stat-label">\u00daltima rega</div>
          <div class="stat-value" style="color:${color}">${dayLabel(days)}</div>
          <div class="stat-label">${streetWatered[id].toLocaleDateString('pt-PT',{weekday:'long',day:'numeric',month:'long'})}</div>
        </div>
      </div>
    </div>
    <div>
      <div class="section-title">&#127795; Arvoredo <span style="color:#cbd5e1;font-weight:400;text-transform:none">(${trees.length} \u00e1rvore${trees.length!==1?'s':''})</span></div>
      ${trees.length === 0
        ? `<div style="color:#94a3b8;font-size:13px;padding:8px 0">Nenhuma \u00e1rvore atribu\u00edda a este tro\u00e7o.</div>`
        : `<div class="species-list">
            ${species.slice(0,10).map(([sp,n],i)=>`
              <div class="species-pill">
                <div class="species-dot" style="background:${green[i%5]}"></div>
                <div class="species-name">${sp}</div>
                <div class="species-count">${n}</div>
              </div>`).join('')}
            ${species.length>10?`<div style="color:#94a3b8;font-size:11px;padding:4px 0">+${species.length-10} esp\u00e9cies\u2026</div>`:''}
          </div>`}
    </div>`;
  panel.classList.add('open');
}

function closePanel() { panel.classList.remove('open'); selectedStreetId = null; }

// Draw mode
function toggleDraw() { if (drawMode) cancelDraw(); else startDraw(); }
function startDraw() {
  drawMode=true; drawPoints=[]; clearDrawing(); closePanel();
  map.getContainer().style.cursor='crosshair';
  document.getElementById('draw-hint').style.display='flex';
  document.getElementById('btn-select').classList.add('active');
}
function cancelDraw() {
  drawMode=false; clearDrawing(); clearAreaSelection();
  map.getContainer().style.cursor='';
  document.getElementById('draw-hint').style.display='none';
  document.getElementById('btn-select').classList.remove('active');
}
function clearDrawing() {
  if (drawLayer) { map.removeLayer(drawLayer); drawLayer=null; }
  drawDots.forEach(d=>map.removeLayer(d)); drawDots=[];
}
function updateDrawLayer() {
  if (drawLayer) map.removeLayer(drawLayer);
  if (drawPoints.length<2) return;
  drawLayer=L.polygon(drawPoints,{color:'#6366f1',fillColor:'#818cf8',fillOpacity:.08,dashArray:'6 4',weight:2,interactive:false}).addTo(map);
}
function clearAreaSelection() {
  areaSelectedIds.forEach(id => { if (streetLayers[id]) streetLayers[id].layer.setStyle(streetStyle(id)); });
  areaSelectedIds.clear();
}
function finishDraw() {
  if (drawPoints.length<3) { cancelDraw(); return; }
  drawMode=false; map.getContainer().style.cursor='';
  document.getElementById('draw-hint').style.display='none';
  document.getElementById('btn-select').classList.remove('active');
  clearAreaSelection();
  Object.entries(streetLayers).forEach(([id,{layer,geomWGS}]) => {
    if (streetInPolygon(geomWGS)) {
      areaSelectedIds.add(id);
      layer.setStyle({color:'#6366f1',weight:5,opacity:1,dashArray:null});
      layer.bringToFront();
    }
  });
  if (areaSelectedIds.size===0) { showToast('Nenhuma rua nessa \u00e1rea'); clearDrawing(); return; }
  openWaterModal('area','now');
}
map.on('click', function(e) {
  if (!drawMode) return;
  drawPoints.push([e.latlng.lat, e.latlng.lng]);
  drawDots.push(L.circleMarker(e.latlng,{radius:4,color:'#4f46e5',fillColor:'#6366f1',fillOpacity:1,weight:2,interactive:false}).addTo(map));
  updateDrawLayer();
});
document.addEventListener('keydown', e => { if (e.key==='Escape'&&drawMode) cancelDraw(); });

// Water modal
function pad(n) { return String(n).padStart(2,'0'); }
function localDatetimeValue(date) {
  const d = date || new Date();
  return `${d.getFullYear()}-${pad(d.getMonth()+1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}
function openWaterModal(mode, editMode) {
  waterModalMode = mode;
  waterModalEdit = editMode || 'now';
  const isEdit = waterModalEdit === 'edit';
  const n = mode==='area' ? areaSelectedIds.size : 1;
  const name = mode==='single' && selectedStreetId ? streetLayers[selectedStreetId].data.properties.DESIGNACAO : null;
  const defaultDate = (isEdit && mode==='single' && selectedStreetId)
    ? localDatetimeValue(streetWatered[selectedStreetId])
    : localDatetimeValue();
  document.getElementById('modal-title').textContent = isEdit ? '\u270f\ufe0f Editar Data da Rega' : '\ud83d\udca7 Registar Rega';
  document.getElementById('modal-subtitle').textContent = name || `${n} rua${n!==1?'s':''} selecionada${n!==1?'s':''}`;
  document.getElementById('water-datetime').value = defaultDate;
  document.getElementById('water-modal').classList.add('show');
}
function closeWaterModal() {
  document.getElementById('water-modal').classList.remove('show');
  if (waterModalMode==='area') { clearAreaSelection(); clearDrawing(); }
}
function confirmWater() {
  const val = document.getElementById('water-datetime').value;
  const date = val ? new Date(val) : new Date();
  document.getElementById('water-modal').classList.remove('show');
  if (waterModalMode==='single' && selectedStreetId) {
    applyWater([selectedStreetId], date);
  } else {
    const ids = [...areaSelectedIds];
    applyWater(ids, date);
    clearDrawing(); areaSelectedIds.clear();
    showToast(`\ud83d\udca7 ${ids.length} rua${ids.length!==1?'s':''} atualizada${ids.length!==1?'s':''}!`);
  }
}
function applyWater(ids, date) {
  ids.forEach(id => {
    streetWatered[id] = date;
    streetLayers[id].layer.setStyle(streetStyle(id));
  });
  if (waterModalMode==='single' && selectedStreetId && ids.includes(selectedStreetId)) {
    openPanel(selectedStreetId);
    showToast('\ud83d\udca7 Rega registada!');
  }
}

// Toast
let toastTimer;
function showToast(msg) {
  const t=document.getElementById('toast');
  t.textContent=msg; t.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer=setTimeout(()=>t.classList.remove('show'),2800);
}

// Trees toggle
function toggleTrees() {
  treesVisible=!treesVisible;
  if (treesVisible) { treeGroup.addTo(map); document.getElementById('btn-trees-toggle').classList.remove('active'); }
  else { map.removeLayer(treeGroup); document.getElementById('btn-trees-toggle').classList.add('active'); }
}

// Render
function renderBoundary(geojson) {
  if (!geojson?.features?.length) return;
  L.geoJSON(geojson,{style:{color:'#38bdf8',weight:2,opacity:.4,fillColor:'#38bdf8',fillOpacity:.02,dashArray:'6 5',interactive:false}}).addTo(map);
}

function renderStreets(geojson) {
  geojson.features.forEach(feat => {
    const id = feat.properties.ID || feat.properties.COD_SIG || String(Math.random());
    const geomWGS = convertGeom(feat.geometry);
    const latlngsArr = geomToLatLngs(geomWGS);
    if (!streetWatered[id]) streetWatered[id] = randomDate();
    const style = streetStyle(id); // will be colored (trees unknown yet, assigned later)
    const layer = L.polyline(latlngsArr, { ...style, lineCap:'round', lineJoin:'round' });
    const name = feat.properties.DESIGNACAO || 'Rua sem nome';
    layer.on('mouseover', function(e) {
      if (id!==selectedStreetId && !areaSelectedIds.has(id)) this.setStyle({weight:5,opacity:1});
      const days=daysAgo(streetWatered[id]);
      this.bindTooltip(`<b>${name}</b><br><span style="color:${dayColor(days)}">${dayLabel(days)}</span>`,
        {sticky:true,className:'dark-tip',direction:'top',offset:[0,-4]}).openTooltip(e.latlng);
    });
    layer.on('mouseout', function() {
      if (id!==selectedStreetId && !areaSelectedIds.has(id)) this.setStyle(streetStyle(id));
      this.closeTooltip();
    });
    layer.on('click', function(e) {
      if (drawMode) return;
      L.DomEvent.stopPropagation(e);
      if (selectedStreetId && streetLayers[selectedStreetId])
        streetLayers[selectedStreetId].layer.setStyle(streetStyle(selectedStreetId));
      this.setStyle({weight:5,opacity:1,dashArray:null});
      this.bringToFront();
      openPanel(id);
    });
    layer.addTo(map);
    streetLayers[id] = { layer, data: feat, geomWGS };
  });
}

function renderTrees(features) {
  features.forEach(feat => {
    if (!feat.geometry?.coordinates) return;
    const [lon, lat] = feat.geometry.coordinates;
    const sp = getSpeciesName(feat.properties);
    const m = L.circleMarker([lat,lon],{radius:3,color:'#16a34a',fillColor:'#22c55e',fillOpacity:.8,weight:1,interactive:true});
    m.bindTooltip(`<b>${sp}</b>`,{className:'dark-tip',direction:'top',offset:[0,-4]});
    treeGroup.addLayer(m);
  });
}

// Load
function setLoadingText(t) { document.getElementById('loading-text').textContent=t; }

async function loadAll() {
  try {
    setLoadingText('A carregar limite de Arroios\u2026');
    renderBoundary(ARROIOS_BOUNDARY_DATA);

    setLoadingText('A carregar rede vi\u00e1ria\u2026');
    renderStreets(REDE_VIARIA_DATA);
    document.getElementById('chip-streets').textContent = `${Object.keys(streetLayers).length} ruas`;

    setLoadingText('A carregar arvoredo\u2026');
    try {
      const tRes = await fetch(ARCGIS_TREES);
      if (tRes.ok) {
        const tJson = await tRes.json();
        treeData = tJson.features || [];
        renderTrees(treeData);
        document.getElementById('chip-trees').textContent = `${treeData.length} \u00e1rvores`;
      }
    } catch(e) { console.warn('Arvoredo:', e.message); }

    setLoadingText('A calcular \u00e1rvores por tro\u00e7o\u2026');
    buildTreeAssignment();

    const loader=document.getElementById('loading');
    loader.classList.add('hidden');
    setTimeout(()=>loader.style.display='none',450);
  } catch(err) {
    document.getElementById('loading-text').textContent='Erro: '+err.message;
    console.error(err);
  }
}

map.on('click', function() { if (!drawMode) closePanel(); });
loadAll();
'@

$html = $html.Substring(0, $jsStart) + $newJS + $html.Substring($jsEnd)

# ── 3. Fix modal title element (add id="modal-title" to h3) ─────────────────
$html = $html -replace '<h3>&#128167; Registar Rega</h3>', '<h3 id="modal-title">&#128167; Registar Rega</h3>'
# Also fix if the h3 doesn't have the emoji yet
if (-not $html.Contains('id="modal-title"')) {
  $html = $html -replace '(<div class="modal-box">[\s\S]*?<h3)', '$1 id="modal-title"'
}

# ── 4. Add panel-footer CSS ──────────────────────────────────────────────────
$panelFooterCSS = @'

    #panel-footer { display:flex; gap:8px; padding:14px; border-top:1px solid #f1f5f9; }
    .pfooter-btn { flex:1; padding:11px 8px; border-radius:10px; border:none; font-size:13px; font-weight:700; cursor:pointer; transition:opacity .15s,transform .1s; }
    .pfooter-water { background:linear-gradient(135deg,#22c55e,#16a34a); color:white; box-shadow:0 2px 10px rgba(34,197,94,.25); }
    .pfooter-water:hover { opacity:.9; }
    .pfooter-edit { background:#f1f5f9; color:#475569; border:1px solid #e2e8f0; }
    .pfooter-edit:hover { background:#e2e8f0; }
'@
$html = $html -replace '(\.leaflet-control-zoom a \{)', "$panelFooterCSS`r`n    `$1"

# ── 5. Write result ──────────────────────────────────────────────────────────
[System.IO.File]::WriteAllText(
  'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html',
  $html,
  [System.Text.Encoding]::UTF8)

$size = (Get-Item 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html').Length
Write-Host "Done. Size: $size bytes"
