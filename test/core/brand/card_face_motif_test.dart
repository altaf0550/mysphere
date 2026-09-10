import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/brand/card_brand.dart';
import 'package:mysphere/core/brand/card_face_motif.dart';

void main() {
  test('known banks keep a stable motif', () {
    expect(motifForBrand(resolveBankBrand('HDFC Bank')), CardFaceMotif.chevrons);
    expect(
      motifForBrand(resolveBankBrand('State Bank of India')),
      CardFaceMotif.mandala,
    );
    expect(motifForBrand(resolveBankBrand('ICICI Bank')), CardFaceMotif.gem);
    expect(motifForBrand(resolveBankBrand('Axis Bank')), CardFaceMotif.waves);
    expect(
      motifForBrand(resolveBankBrand('IndusInd Bank')),
      CardFaceMotif.mesh,
    );
  });

  test('the same unknown bank always gets the same motif', () {
    final a = motifForBrand(resolveBankBrand('Saraswat Co-operative Bank'));
    final b = motifForBrand(resolveBankBrand('saraswat co-operative bank'));
    expect(a, b);
  });
}
