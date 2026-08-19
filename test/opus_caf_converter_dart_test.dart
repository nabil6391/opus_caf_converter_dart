import 'dart:io';
import 'dart:typed_data';

import 'package:opus_caf_converter_dart/opus_caf_converter_dart.dart';
import 'package:opus_caf_converter_dart/src/caf_models.dart';
import 'package:opus_caf_converter_dart/src/opus_models.dart';
import 'package:test/test.dart';

void main() {
  group('Test Opus Conversion', () {
    final opusCaf = OpusCaf();

    setUp(() {
      // Additional setup goes here.
    });

    test('Compare Output with FFMPEG CAF', () async {
      final inputFile = 'example/assets/sample4.opus';
      final outputFileCode = 'example/assets/sample4test.caf';
      final outputCorrect = 'example/assets/sample4.caf';

      await convertAndTestOutput(
          opusCaf, inputFile, outputFileCode, outputCorrect);
    });
  });

  group('Test packet table encoding', () {
    final table = PacketTable(
      header: PacketTableHeader(
        numberPackets: 0,
        numberValidFrames: 0,
        primingFrames: 0,
        remainderFrames: 0,
      ),
      entries: [],
    );

    test('encodeVarint writes a zero byte for 0', () {
      expect(table.encodeVarint(0), [0]);
      expect(table.encodeVarint(5), [5]);
    });

    test('PacketTable.encode includes a byte for size-0 packets', () {
      final encoded = PacketTable(
        header: PacketTableHeader(
          numberPackets: 3,
          numberValidFrames: 0,
          primingFrames: 0,
          remainderFrames: 0,
        ),
        entries: [5, 0, 6],
      ).encode();

      expect(encoded.length, 24 + 3);
      expect(encoded.sublist(24), [5, 0, 6]);
    });
  });

  group('Test opus data reading', () {
    test('skips zero-length Ogg padding segments', () {
      final dir = Directory.systemTemp.createTempSync('opus_caf_test');
      final file = File('${dir.path}/padding.ogg');
      file.writeAsBytesSync(_oggPage(segmentSizes: [5, 0, 6]));

      final reader = OggReader(file.path);
      try {
        final data = reader.readOpusData();
        expect(data.trailingData, [5, 6]);
        expect(data.audioData.length, 11);
      } finally {
        reader.close();
        dir.deleteSync(recursive: true);
      }
    });
  });
}

Future<void> convertAndTestOutput(OpusCaf opusCaf, String inputFile,
    String outputFileCode, String outputCorrect) async {
  opusCaf.convertOpusToCaf(inputFile, outputFileCode);
  print('Conversion complete from $inputFile to $outputFileCode');

  final contents1 = await File(outputCorrect).readAsBytes();
  final contents2 = await File(outputFileCode).readAsBytes();

  if (contents2.length != contents1.length) {
    print(
        'contents of input differ when decoding and reencoding, correct: ${contents1.length} wrong: ${contents2.length}');
    assert(false);
  } else {
    for (var i = 0; i < contents1.length; i++) {
      if (contents2[i] != contents1[i]) {
        print(
            'contents of output differ starting at offset $i ${contents1[i].toRadixString(16)} ${contents2[i].toRadixString(16)}');
        assert(false);
        break;
      }
    }
  }
  assert(true);
}

Uint8List _oggPage({required List<int> segmentSizes}) {
  final payloadLength = segmentSizes.fold<int>(0, (sum, s) => sum + s);
  final data = Uint8List(pageHeaderLen + segmentSizes.length + payloadLength);
  data.setRange(0, 4, 'OggS'.codeUnits);
  data[26] = segmentSizes.length;
  data.setRange(
      pageHeaderLen, pageHeaderLen + segmentSizes.length, segmentSizes);
  return data;
}
