$html    = Get-Content -Raw 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html' -Encoding UTF8
$redes   = Get-Content -Raw 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/geojson/rede_viaria_arroios.geojson' -Encoding UTF8
$arroios = Get-Content -Raw 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/geojson/arroios.geojson' -Encoding UTF8

$anchor = 'proj4.defs('
$idx = $html.IndexOf($anchor)
if ($idx -lt 0) { Write-Error 'Anchor not found'; exit 1 }

$inject = "// --- Embedded GeoJSON data ---`nconst REDE_VIARIA_DATA = $redes;`nconst ARROIOS_BOUNDARY_DATA = $arroios;`n`n"

$result = $html.Substring(0, $idx) + $inject + $html.Substring($idx)

[System.IO.File]::WriteAllText(
  'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html',
  $result,
  [System.Text.Encoding]::UTF8
)

$size = (Get-Item 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main/public/rega.html').Length
Write-Host "Done. Size: $size bytes"
