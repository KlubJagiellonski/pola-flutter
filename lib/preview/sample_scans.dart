import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pola_flutter/models/search_result.dart';
import 'package:pola_flutter/preview/company_choice.dart';

const showCompanyPreview =
    kDebugMode && bool.fromEnvironment('POLA_223_PREVIEW');

/// Local design fixtures only. Two products from the same sample company
/// share one selection. Real search results are never matched by name.
class SampleScans {
  final _orchard = ValueNotifier<CompanyChoice?>(null);
  final _bakery = ValueNotifier<CompanyChoice?>(null);
  final _deli = ValueNotifier<CompanyChoice?>(CompanyChoice.avoid);

  late final _samples = [
    _result(
      'Sady nad Pilicą',
      '0000000000017',
      100,
      'Rodzinna tłocznia z okolic Grójca. Produkuje soki i przeciery z owoców z własnych sadów oraz od okolicznych sadowników.',
    ),
    _result(
      'Miasto Smaku',
      '0000000000024',
      45,
      'Producent gotowych dań i sosów. W zakładzie pod Łodzią powstają m.in. zupy i dania warzywne.',
    ),
    _result(
      'Piekarnia Kłos',
      '0000000000031',
      90,
      'Piekarnia wypieka chleb na zakwasie i dostarcza go do okolicznych sklepów.',
    ),
    _result(
      'Sady nad Pilicą',
      '0000000000048',
      100,
      'Rodzinna tłocznia z okolic Grójca. Produkuje soki i przeciery z owoców z własnych sadów oraz od okolicznych sadowników.',
    ),
  ];

  late final _choices =
      Map<SearchResult, ValueNotifier<CompanyChoice?>>.identity()
        ..[_samples[0]] = _orchard
        ..[_samples[1]] = _deli
        ..[_samples[2]] = _bakery
        ..[_samples[3]] = _orchard;

  ValueNotifier<CompanyChoice?>? choiceFor(SearchResult result) =>
      _choices[result];

  late List<SearchResult> results = [_samples[2], _samples[1], _samples[0]];
  int _next = 3;
  String get nextCode => _samples[_next].code!;

  void scanNext() {
    final sample = _samples[_next];
    _next = (_next + 1) % _samples.length;
    if (_next == 0) _next = 1;
    results = [
      for (final item in results)
        if (choiceFor(item) != choiceFor(sample)) item,
      sample,
    ];
  }

  SearchResult _result(
    String name,
    String code,
    int score,
    String description,
  ) => SearchResult.fromJson({
    'code': code,
    'name': name,
    'companies': [
      {
        'name': name,
        'description': description,
        'plScore': score,
        'plCapital': score == 45 ? 10 : 100,
        'plWorkers': 1,
        'plRnD': score == 100 ? 1 : 0,
        'plRegistered': 1,
        'plNotGlobEnt': score == 45 ? 0 : 1,
      },
    ],
  });
}

final sampleScans = SampleScans();

/// Tapping the sample barcode simulates a scan on devices without cameras.
class SampleCamera extends StatelessWidget {
  const SampleCamera({required this.onScan, required this.code, super.key});
  final VoidCallback onScan;
  final String code;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Color(0xFF353D25),
          Color(0xFF8F9D46),
          Color(0xFFC9C776),
          Color(0xFF859842),
          Color(0xFF373F24),
        ],
        stops: [0, 0.12, 0.45, 0.84, 1],
      ),
    ),
    child: Center(
      child: GestureDetector(
        key: const ValueKey('sample-code'),
        behavior: HitTestBehavior.opaque,
        onTap: onScan,
        child: Semantics(
          label: 'Symuluj kolejny skan',
          button: true,
          child: Transform.rotate(
            angle: -.045,
            child: Container(
              width: 316,
              height: 224,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFC9C7AB),
                    Color(0xFFF9F7ED),
                    Color(0xFFFEFCF3),
                    Color(0xFFD8D5BD),
                  ],
                  stops: [0, 0.22, 0.7, 1],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomPaint(
                    size: const Size(202, 108),
                    painter: _BarcodePainter(code),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${code[0]}  ${code.substring(1, 7)}  ${code.substring(7)}',
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xff242319),
                      letterSpacing: 4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

// The sample codes all start with zero and use the same left-hand parity.
class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.code);
  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    const digits = [
      '0001101',
      '0011001',
      '0010011',
      '0111101',
      '0100011',
      '0110001',
      '0101111',
      '0111011',
      '0110111',
      '0001011',
    ];
    String group(int from) => code
        .substring(from, from + 6)
        .split('')
        .map((d) => digits[int.parse(d)])
        .join();
    final right = group(7)
        .split('')
        .map((bit) => bit == '1' ? '0' : '1')
        .join();
    final bars = '101${group(1)}01010${right}101';
    final paint = Paint()..color = const Color(0xff242319);
    final unit = size.width / bars.length;
    for (var i = 0; i < bars.length; i++) {
      if (bars[i] == '1') {
        canvas.drawRect(Rect.fromLTWH(i * unit, 0, unit, size.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter oldDelegate) => code != oldDelegate.code;
}
