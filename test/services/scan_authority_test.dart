import 'package:flick/services/scanner/scan_authority.dart';
import 'package:test/test.dart';

void main() {
  group('ScanAuthority', () {
    test('coordinates one active scan per root across owners', () {
      final authority = ScanAuthority();
      final first = authority.tryBegin('/music', owner: 'manual');
      expect(first, isNotNull);
      expect(authority.tryBegin('/music', owner: 'observer'), isNull);
      expect(authority.tryBegin('/other', owner: 'observer'), isNotNull);

      authority.finish(first!, authoritative: false);
      final second = authority.tryBegin('/music', owner: 'observer');
      expect(second, isNotNull);
    });

    test('invalidation stops active scans from publishing authority', () {
      final authority = ScanAuthority();
      final token = authority.tryBegin('/music')!;
      token.markAuthoritative();
      authority.invalidateRoot('/music', reason: 'volume_changed');
      expect(token.isCurrent, isFalse);
      expect(token.isInvalidated, isTrue);
      expect(token.invalidatedReason, 'volume_changed');
      authority.finish(token, authoritative: true);
      expect(authority.lastAuthoritativeGeneration('/music'), 0);
      expect(authority.invalidationCount('/music'), 1);
    });

    test('only current marked tokens advance authoritative generation', () {
      final authority = ScanAuthority();
      final token = authority.tryBegin('/music')!;
      authority.finish(token, authoritative: true);
      expect(authority.lastAuthoritativeGeneration('/music'), 0);

      final second = authority.tryBegin('/music')!;
      second.markAuthoritative();
      authority.finish(second, authoritative: true);
      expect(authority.lastAuthoritativeGeneration('/music'), second.generation);
    });

    test('cancelling a token invalidates it and releases the root', () {
      final authority = ScanAuthority();
      final token = authority.tryBegin('/music')!;
      authority.cancel(token);
      expect(token.isCancelled, isTrue);
      expect(token.isCurrent, isFalse);
      expect(authority.tryBegin('/music'), isNotNull);
    });

    test('invalidateAll covers every known root', () {
      final authority = ScanAuthority();
      final a = authority.tryBegin('/a')!;
      final b = authority.tryBegin('/b')!;
      authority.invalidateAll(reason: 'storage_change');
      expect(a.isCurrent, isFalse);
      expect(b.isCurrent, isFalse);
      expect(authority.lastInvalidationReason('/a'), 'storage_change');
    });
  });

  group('DirectoryCacheEligibility', () {
    DirectoryCacheEligibility eligible({
      DirectoryCacheMode mode = DirectoryCacheMode.verifiedReuse,
      bool fullScan = false,
      bool deepScan = false,
      bool providerVerified = true,
      bool rootIdentityMatches = true,
      bool permissionGrantMatches = true,
      bool generationMatches = true,
      bool directoryTimestampPresent = true,
      bool providerReportsStableDirectoryTimestamps = true,
    }) => DirectoryCacheEligibility(
      mode: mode,
      fullScan: fullScan,
      deepScan: deepScan,
      providerVerified: providerVerified,
      rootIdentityMatches: rootIdentityMatches,
      permissionGrantMatches: permissionGrantMatches,
      generationMatches: generationMatches,
      directoryTimestampPresent: directoryTimestampPresent,
      providerReportsStableDirectoryTimestamps:
          providerReportsStableDirectoryTimestamps,
    );

    test('default observe-only and disabled modes never reuse', () {
      expect(
        eligible(mode: DirectoryCacheMode.observeOnly).canReuseSubtree,
        isFalse,
      );
      expect(
        eligible(mode: DirectoryCacheMode.disabled).canReuseSubtree,
        isFalse,
      );
    });

    test('verified provider with matching identity may reuse', () {
      expect(eligible().canReuseSubtree, isTrue);
    });

    test('full and deep scans always bypass reuse', () {
      expect(eligible(fullScan: true).canReuseSubtree, isFalse);
      expect(eligible(deepScan: true).canReuseSubtree, isFalse);
    });

    test('any missing safety input falls back to enumeration', () {
      expect(eligible(providerVerified: false).canReuseSubtree, isFalse);
      expect(eligible(rootIdentityMatches: false).canReuseSubtree, isFalse);
      expect(eligible(permissionGrantMatches: false).canReuseSubtree, isFalse);
      expect(eligible(generationMatches: false).canReuseSubtree, isFalse);
      expect(eligible(directoryTimestampPresent: false).canReuseSubtree, isFalse);
      expect(
        eligible(providerReportsStableDirectoryTimestamps: false)
            .canReuseSubtree,
        isFalse,
      );
    });
  });
}
