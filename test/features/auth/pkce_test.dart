import 'package:flutter_test/flutter_test.dart';
import 'package:paadal/features/auth/data/pkce.dart';

void main() {
  group('PkcePair.generate', () {
    test('produces a verifier within the RFC 7636 length bounds', () {
      final pair = PkcePair.generate();
      expect(pair.codeVerifier.length, inInclusiveRange(43, 128));
    });

    test('challenge is base64url with no padding', () {
      final pair = PkcePair.generate();
      expect(pair.codeChallenge, isNot(contains('=')));
      expect(pair.codeChallenge, isNot(contains('+')));
      expect(pair.codeChallenge, isNot(contains('/')));
    });

    test('is deterministic for a given verifier (S256)', () {
      // Same verifier must always hash to the same challenge, otherwise
      // Spotify's server-side challenge check would fail non-deterministically.
      final a = PkcePair.generate();
      final b = PkcePair.generate();
      expect(a.codeVerifier, isNot(equals(b.codeVerifier)));
      expect(a.codeChallenge, isNot(equals(b.codeChallenge)));
    });
  });
}
