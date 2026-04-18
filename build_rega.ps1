$base    = 'C:/Users/manue/Downloads/mepa-app-main/mepa-app-main'
$tpl     = "$base/public/index_template.html"
$out     = "$base/public/rega.html"
$arroios = "$base/public/geojson/arroios.geojson"
$arvored = "$base/public/geojson/arvoredo.geojson"

Write-Host "Reading template..."
$html = [System.IO.File]::ReadAllText($tpl, [System.Text.Encoding]::UTF8)

Write-Host "Reading arroios.geojson..."
$dataArroios = Get-Content $arroios -Raw -Encoding UTF8

Write-Host "Reading arvoredo.geojson ($([Math]::Round((Get-Item $arvored).Length/1kb))KB)..."
$dataArvored = Get-Content $arvored -Raw -Encoding UTF8

Write-Host "Injecting..."
$html = $html.Replace('INJECT_ARROIOS', $dataArroios)
$html = $html.Replace('INJECT_ARVOREDO', $dataArvored)

[System.IO.File]::WriteAllText($out, $html, [System.Text.Encoding]::UTF8)
$kb = [Math]::Round((Get-Item $out).Length / 1kb)
Write-Host "Done! $out ($kb KB)"
