# Rasterize the same original vector geometry as Android's ic_launcher.xml.
Add-Type -AssemblyName System.Drawing
$iconDirectory = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../ios/Runner/Assets.xcassets/AppIcon.appiconset'))
$catalog = Get-Content -LiteralPath (Join-Path $iconDirectory 'Contents.json') -Raw | ConvertFrom-Json
$coordinates = @(@(25,77),@(25,35),@(40,51),@(54,28),@(69,48),@(85,25),@(85,43),@(79,43),@(79,39),@(69,60),@(54,41),@(41,64),@(32,54),@(32,77))
$points = [Drawing.PointF[]]@($coordinates | ForEach-Object { [Drawing.PointF]::new($_[0], $_[1]) })
foreach ($icon in ($catalog.images | Sort-Object filename -Unique)) {
    $pixels = [int]([double]($icon.size -split 'x')[0] * [int]($icon.scale -replace 'x',''))
    $bitmap = [Drawing.Bitmap]::new($pixels, $pixels, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $graphics.Clear([Drawing.Color]::FromArgb(128,83,244))
        $graphics.ScaleTransform(($pixels / 108.0), ($pixels / 108.0))
        $graphics.FillPolygon([Drawing.Brushes]::White, $points)
        $bitmap.Save((Join-Path $iconDirectory $icon.filename), [Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}
Write-Output 'Generated MoneyMind iOS icon sizes from the Android vector.'
