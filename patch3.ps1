$src = 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html'
$html = [System.IO.File]::ReadAllText($src, [System.Text.Encoding]::UTF8)

# ── 1. Embed arvoredo.geojson before proj4.defs ───────────────────────────────
$arvoredoPath = 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/geojson/arvoredo.geojson'
$arvoredoData = [System.IO.File]::ReadAllText($arvoredoPath, [System.Text.Encoding]::UTF8)

if (-not $html.Contains('ARVOREDO_DATA')) {
  $anchor = 'proj4.defs('
  $idx = $html.IndexOf($anchor)
  $inject = "// --- Embedded arvoredo ---`nconst ARVOREDO_DATA = $arvoredoData;`n`n"
  $html = $html.Substring(0, $idx) + $inject + $html.Substring($idx)
  Write-Host "Arvoredo embedded."
} else {
  Write-Host "Arvoredo already embedded, skipping."
}

# ── 2. Fix streetStyle: undefined check instead of length > 0 ────────────────
$oldStreetStyle = 'function streetStyle(id) {
  const hasTrees=(streetTreeMap[id]||[]).length>0;
  if (!hasTrees) return { color:''#b0bec5'', weight:1.5, opacity:0.55, dashArray:''4 6'' };
  const days=daysAgo(streetWatered[id]);
  return { color:dayColor(days), weight:2.5, opacity:.85, dashArray:null };
}'

$newStreetStyle = 'function streetStyle(id) {
  // undefined = tree assignment not yet run -> keep colored
  if (streetTreeMap[id] === undefined) return initialStyle(id);
  const hasTrees = streetTreeMap[id].length > 0;
  if (!hasTrees) return { color:''#b0bec5'', weight:1.5, opacity:0.55, dashArray:''4 6'' };
  const days = daysAgo(streetWatered[id]);
  return { color:dayColor(days), weight:2.5, opacity:.85, dashArray:null };
}'

if ($html.Contains($oldStreetStyle)) {
  $html = $html.Replace($oldStreetStyle, $newStreetStyle)
  Write-Host "streetStyle fixed."
} else {
  # Try direct index replacement
  $idx = $html.IndexOf('function streetStyle(id) {')
  if ($idx -ge 0) {
    $endIdx = $html.IndexOf('}', $idx + 50)
    # find the closing brace of the function (next } after the inner })
    $endIdx = $html.IndexOf('}', $endIdx + 1) + 1
    $replacement = 'function streetStyle(id) {
  if (streetTreeMap[id] === undefined) return initialStyle(id);
  const hasTrees = streetTreeMap[id].length > 0;
  if (!hasTrees) return { color:''#b0bec5'', weight:1.5, opacity:0.55, dashArray:''4 6'' };
  const days = daysAgo(streetWatered[id]);
  return { color:dayColor(days), weight:2.5, opacity:.85, dashArray:null };
}'
    $html = $html.Substring(0, $idx) + $replacement + $html.Substring($endIdx)
    Write-Host "streetStyle fixed (index method)."
  } else {
    Write-Host "WARNING: streetStyle not found"
  }
}

# ── 3. Fix toggleTrees to use embedded data instead of fetch ─────────────────
$oldToggle = 'async function toggleTrees(show){
  if(show){
    if(!treesLoaded){
      document.getElementById(''cb-trees'').disabled=true;
      showToast(''A carregar arvoredo\u2026'');
      try{
        const res=await fetch(ARVOREDO_URL);
        if(res.ok){
          const json=await res.json();
          treeData=json.features||[];
          renderTrees(treeData);
          treesLoaded=true;
          buildTreeAssignment();
        }
      }catch(e){ showToast(''Erro ao carregar arvoredo''); console.warn(e); }
      document.getElementById(''cb-trees'').disabled=false;
    }
    treeGroup.addTo(map);
    treesVisible=true;
  } else {
    map.removeLayer(treeGroup);
    treesVisible=false;
  }
}'

$newToggle = 'function toggleTrees(show){
  if(show){
    if(!treesLoaded){
      treeData = ARVOREDO_DATA.features || [];
      renderTrees(treeData);
      treesLoaded = true;
      buildTreeAssignment();
    }
    treeGroup.addTo(map);
    treesVisible = true;
  } else {
    map.removeLayer(treeGroup);
    treesVisible = false;
  }
}'

$idxToggle = $html.IndexOf('async function toggleTrees(show){')
if ($idxToggle -lt 0) { $idxToggle = $html.IndexOf('function toggleTrees(show){') }

if ($idxToggle -ge 0) {
  # Find end of function: find the closing } at the same nesting level
  $depth = 0; $i = $idxToggle; $endToggle = -1
  while ($i -lt $html.Length) {
    if ($html[$i] -eq '{') { $depth++ }
    elseif ($html[$i] -eq '}') {
      $depth--
      if ($depth -eq 0) { $endToggle = $i + 1; break }
    }
    $i++
  }
  if ($endToggle -gt 0) {
    $html = $html.Substring(0, $idxToggle) + $newToggle + $html.Substring($endToggle)
    Write-Host "toggleTrees fixed."
  } else { Write-Host "WARNING: toggleTrees end not found" }
} else { Write-Host "WARNING: toggleTrees not found" }

# ── 4. Write result ───────────────────────────────────────────────────────────
[System.IO.File]::WriteAllText($src, $html, [System.Text.Encoding]::UTF8)
$size = (Get-Item $src).Length
Write-Host "Done. Size: $size bytes"
