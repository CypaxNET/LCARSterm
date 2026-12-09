# Weather icons

Icons from **Meteocons** by Bas Milius (https://meteocons.com,
https://github.com/basmilius/meteocons), style "monochrome", MIT license
(see `LICENSE.txt`).

Converted to PNG (256 x 256 px) in the LCARS color `#FFCC99`:

```sh
npm pack @meteocons/svg-static && tar xzf meteocons-svg-static-*.tgz
for n in <icon names>; do
  sed 's/currentColor/#FFCC99/g' package/monochrome/$n.svg > tmp.svg
  rsvg-convert -w 256 -h 256 tmp.svg -o $n.png
done
```

The mapping from WMO weather codes to icon names is in
`code/WeatherReport.cpp` (`WeatherReport::iconName()`).
