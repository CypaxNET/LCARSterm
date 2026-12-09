/**
* @file helperFunctions.js
*
* @brief Various helper functions for QML context.
* @author Cypax
**/

function addLeadingZeros(number, length) {
    var num = '' + number;
    while (num.length < length) num = '0' + num;
    return num;
}


function rgbToHsl(r, g, b) {
  r /= 255
  g /= 255
  b /= 255
  var max = Math.max(r, g, b), min = Math.min(r, g, b)
  var h, s, l = (max + min) / 2
  if (max == min) {
    h = s = 0
  } else {
    var d = max - min
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
    switch (max) {
    case r:
      h = (g - b) / d + (g < b ? 6 : 0)
      break
    case g:
      h = (b - r) / d + 2
      break
    case b:
      h = (r - g) / d + 4
      break
    }
    h /= 6;
  }
  return {"h":h, "s":s, "l":l};
}

function colorToRgb(aColor) {
    var ic = aColor.toString()
    var r = parseInt(ic.substr(1, 2), 16)
    var g = parseInt(ic.substr(3, 2), 16)
    var b = parseInt(ic.substr(5, 2), 16)
    return {"r":r, "g":g, "b":b};
}

function colormix(aColor, bColor) {
    var ic1 = aColor.toString()
    var r1 = parseInt(ic1.substr(1, 2), 16)
    var g1 = parseInt(ic1.substr(3, 2), 16)
    var b1 = parseInt(ic1.substr(5, 2), 16)

    var ic2 = bColor.toString()
    var r2 = parseInt(ic2.substr(1, 2), 16)
    var g2 = parseInt(ic2.substr(3, 2), 16)
    var b2 = parseInt(ic2.substr(5, 2), 16)

    var r = (r1+r2)/2
    var g = (g1+g2)/2
    var b = (b1+b2)/2

    return Qt.rgba(r/255,g/255,b/255,1);
}

