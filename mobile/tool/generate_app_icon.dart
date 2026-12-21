import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Skrip pembangkit ikon aplikasi KendalaKu (PNG 1024x1024) tanpa dependensi eksternal.
/// Menggambar kotak membulat bergradien Indigo (#6C5CE7 -> #8E78FF) dengan ikon papan klip
/// dan tanda seru putih seperti logo pada halaman login.
void main() {
  const size = 1024;
  final outDir = Directory('assets/icon');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  final fullIcon = _renderIcon(size: size, includeBackground: true);
  File('assets/icon/app_icon.png').writeAsBytesSync(_encodePng(size, size, fullIcon));

  final foregroundIcon = _renderIcon(size: size, includeBackground: false);
  File('assets/icon/app_icon_foreground.png')
      .writeAsBytesSync(_encodePng(size, size, foregroundIcon));

  stdout.writeln('Generated assets/icon/app_icon.png (1024x1024) & app_icon_foreground.png');
}

Uint8List _renderIcon({required int size, required bool includeBackground}) {
  final pixels = Uint8List(size * size * 4);
  final s = size.toDouble();

  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      final offset = (y * size + x) * 4;
      final nx = x / s;
      final ny = y / s;

      // 1. Latar kotak membulat dengan gradien #6C5CE7 -> #8E78FF
      double bgAlpha = 0.0;
      if (includeBackground) {
        final distBg = _sdRoundedBox(nx - 0.5, ny - 0.5, 0.44, 0.44, 0.11);
        bgAlpha = _aa(distBg, 1.5 / s);
      }

      // 2. Papan klip putih (badan papan + klip atas)
      final distBoard = _sdRoundedBox(nx - 0.5, ny - 0.535, 0.20, 0.24, 0.045);
      final distClip = _sdRoundedBox(nx - 0.5, ny - 0.295, 0.085, 0.04, 0.02);
      final boardAlpha = _aa(math.min(distBoard, distClip), 1.5 / s);

      // 3. Lubang / cutout tanda seru di tengah papan klip
      final distExclBar = _sdRoundedBox(nx - 0.5, ny - 0.495, 0.032, 0.095, 0.016);
      final distExclDot = _sdCircle(nx - 0.5, ny - 0.655, 0.034);
      final exclAlpha = _aa(math.min(distExclBar, distExclDot), 1.5 / s);

      // Warna gradien primer
      final t = ((nx + ny) * 0.5).clamp(0.0, 1.0);
      final bgR = (0x6C + (0x8E - 0x6C) * t).round();
      final bgG = (0x5C + (0x78 - 0x5C) * t).round();
      final bgB = (0xE7 + (0xFF - 0xE7) * t).round();

      // Putih ikon dikurangi cutout tanda seru
      final fgAlpha = (boardAlpha * (1.0 - exclAlpha)).clamp(0.0, 1.0);

      if (includeBackground) {
        final outA = bgAlpha;
        final r = (bgR * (1.0 - fgAlpha) + 255 * fgAlpha).round().clamp(0, 255);
        final g = (bgG * (1.0 - fgAlpha) + 255 * fgAlpha).round().clamp(0, 255);
        final b = (bgB * (1.0 - fgAlpha) + 255 * fgAlpha).round().clamp(0, 255);
        pixels[offset] = r;
        pixels[offset + 1] = g;
        pixels[offset + 2] = b;
        pixels[offset + 3] = (outA * 255).round().clamp(0, 255);
      } else {
        pixels[offset] = 255;
        pixels[offset + 1] = 255;
        pixels[offset + 2] = 255;
        pixels[offset + 3] = (fgAlpha * 255).round().clamp(0, 255);
      }
    }
  }
  return pixels;
}

double _sdRoundedBox(double px, double py, double bx, double by, double r) {
  final qx = px.abs() - bx + r;
  final qy = py.abs() - by + r;
  final outDist = math.sqrt(math.max(qx, 0.0) * math.max(qx, 0.0) + math.max(qy, 0.0) * math.max(qy, 0.0));
  final inDist = math.min(math.max(qx, qy), 0.0);
  return outDist + inDist - r;
}

double _sdCircle(double px, double py, double r) {
  return math.sqrt(px * px + py * py) - r;
}

double _aa(double sd, double feather) {
  return (0.5 - sd / feather).clamp(0.0, 1.0);
}

Uint8List _encodePng(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder(copy: false);
  for (int y = 0; y < height; y++) {
    raw.addByte(0); // filter type None
    raw.add(Uint8List.sublistView(rgba, y * width * 4, (y + 1) * width * 4));
  }
  final compressed = zlib.encode(raw.takeBytes());

  final png = BytesBuilder();
  png.add(const [137, 80, 78, 71, 13, 10, 26, 10]); // PNG signature

  // IHDR
  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  _writeChunk(png, 'IHDR', ihdr.buffer.asUint8List());
  _writeChunk(png, 'IDAT', Uint8List.fromList(compressed));
  _writeChunk(png, 'IEND', Uint8List(0));
  return png.takeBytes();
}

void _writeChunk(BytesBuilder out, String type, Uint8List data) {
  final len = ByteData(4)..setUint32(0, data.length);
  out.add(len.buffer.asUint8List());
  final typeBytes = Uint8List.fromList(type.codeUnits);
  out.add(typeBytes);
  out.add(data);

  final crcInput = BytesBuilder(copy: false)
    ..add(typeBytes)
    ..add(data);
  final crc = _crc32(crcInput.takeBytes());
  final crcBytes = ByteData(4)..setUint32(0, crc);
  out.add(crcBytes.buffer.asUint8List());
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  int c = n;
  for (int k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  }
  return c;
});

int _crc32(Uint8List bytes) {
  int c = 0xffffffff;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xff] ^ (c >>> 8);
  }
  return c ^ 0xffffffff;
}
