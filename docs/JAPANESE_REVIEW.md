# Japanese translation review

**Draft, not linguistically verified.** The Japanese translation is a community
contribution shared by email. The contributor used DeepL for the initial draft
and plans to review it gradually. The submitted ARB file was brought up to date
with the current English template, malformed ICU plural syntax was corrected,
and missing strings were added for integration. Technical checks and corrections
do not replace native-speaker approval.

## Try it

1. Open Settings → Interface → Language and select **日本語**.
2. The language option marks the translation as a draft pending native-speaker
   review, just as Spanish and Taglish retain their own draft notices.
3. **English** remains a recognizable escape option in every language.
4. With **System default** selected, Japanese device locales (including `ja_JP`)
   use this same `ja` resource.
5. The language choice persists across restarts. Taglish's optional Baybayin
   labels do not apply to Japanese.

## Review before treating it as approved

- [ ] Native speaker checks natural wording, consistency and polite register.
- [ ] Check onboarding, library navigation, settings, player actions and help on
      an Android device, including narrow screens and enlarged text.
- [ ] Confirm "library" consistently uses ライブラリ rather than 図書館, and check
      other terms that DeepL may have translated out of context.
- [ ] Check count-dependent messages with zero, one and multiple items. Japanese
      does not inflect plurals, so simple `{count}曲` forms are used; unit
      strings such as `songUnit` must not repeat a count shown beside them.
- [ ] Review audio terminology and warnings: bit-perfect bypass, DSP, DSD/DoP,
      fixed USB volume and 432/440 tuning must retain their technical meaning.
- [ ] Confirm library-removal and file-deletion warnings remain unambiguous.
- [ ] Confirm switching back to English and restoring the saved choice work on
      a device.

Keep the draft notice until native-speaker review is complete. Automated tests
cover resource parity, arguments, corrected plural messages and language-switch
behavior; they do not approve the translation or replace device testing.
