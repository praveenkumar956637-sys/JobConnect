import 'package:flutter_test/flutter_test.dart';
import 'package:jobconnect/core/utils/image_url.dart';

void main() {
  const id = '1AbCdEfGhIjKlMnOpQrStUvWxYz_0123-45';

  group('driveFileId', () {
    test('standard sharing links', () {
      expect(driveFileId('https://drive.google.com/file/d/$id/view?usp=sharing'), id);
      expect(driveFileId('https://drive.google.com/file/d/$id/view'), id);
      expect(driveFileId('https://drive.google.com/file/u/0/d/$id/view?usp=drive_link'), id);
      expect(driveFileId('  https://drive.google.com/file/d/$id/view  '), id);
    });

    test('open, uc, thumbnail and download links', () {
      expect(driveFileId('https://drive.google.com/open?id=$id'), id);
      expect(driveFileId('https://drive.google.com/uc?id=$id'), id);
      expect(driveFileId('https://drive.google.com/uc?export=view&id=$id'), id);
      expect(driveFileId('https://drive.google.com/thumbnail?id=$id&sz=w200'), id);
      expect(driveFileId('https://docs.google.com/uc?export=download&id=$id'), id);
      expect(driveFileId('https://drive.usercontent.google.com/download?id=$id&export=download'), id);
    });

    test('folders, documents and non-Drive links have no file id', () {
      expect(driveFileId('https://drive.google.com/drive/folders/$id'), isNull);
      expect(driveFileId('https://docs.google.com/document/d/$id/edit'), isNull);
      expect(driveFileId('https://docs.google.com/spreadsheets/d/$id/edit'), isNull);
      expect(driveFileId('https://example.com/file/d/$id/view'), isNull);
      expect(driveFileId('https://drive.google.com/'), isNull);
      expect(driveFileId('not a link'), isNull);
      expect(driveFileId(''), isNull);
    });

    test('unsafe or too-short ids are refused', () {
      expect(driveFileId('https://drive.google.com/open?id=short'), isNull);
      expect(driveFileId('https://drive.google.com/open?id=$id%22%26evil%3D1'), isNull);
      expect(driveFileId('https://drive.google.com/open?id=${id}x/../y'), isNull);
      expect(driveFileId('https://drive.google.com/file/d/$id.exe/view'), isNull);
    });
  });

  group('validatePhotoLink', () {
    test('empty is fine', () {
      expect(validatePhotoLink(null), isNull);
      expect(validatePhotoLink('  '), isNull);
    });

    test('normal https image links are fine', () {
      expect(validatePhotoLink('https://example.com/me.png'), isNull);
      expect(validatePhotoLink('https://lh3.googleusercontent.com/d/$id'), isNull);
    });

    test('Drive file links are fine', () {
      expect(validatePhotoLink('https://drive.google.com/file/d/$id/view?usp=sharing'), isNull);
    });

    test('not a link, wrong scheme or too long', () {
      expect(validatePhotoLink('example.com/me.png'), isNotNull);
      expect(validatePhotoLink('ftp://example.com/me.png'), isNotNull);
      expect(validatePhotoLink('https://'), isNotNull);
      expect(validatePhotoLink('https://a.com/${'x' * 1001}'), isNotNull);
    });

    test('folders and documents get a clear message', () {
      expect(validatePhotoLink('https://drive.google.com/drive/folders/$id'),
          contains('folder'));
      expect(validatePhotoLink('https://docs.google.com/document/d/$id/edit'),
          contains('document'));
      expect(validatePhotoLink('https://drive.google.com/open?id=short'),
          contains('Could not find'));
    });
  });

  group('photoCandidates', () {
    test('empty or unusable gives nothing to load', () {
      expect(photoCandidates(null), isEmpty);
      expect(photoCandidates(''), isEmpty);
      expect(photoCandidates('not a link'), isEmpty);
      expect(photoCandidates('https://drive.google.com/drive/folders/$id'), isEmpty);
    });

    test('a normal link is used as it is', () {
      expect(photoCandidates(' https://example.com/me.png '),
          ['https://example.com/me.png']);
    });

    test('a Drive link becomes three direct image URLs', () {
      final urls = photoCandidates('https://drive.google.com/file/d/$id/view?usp=sharing');
      expect(urls.length, 3);
      for (final url in urls) {
        expect(url, startsWith('https://'));
        expect(url, contains(id));
        expect(url, isNot(contains('/view')));
      }
      expect(urls.first, contains('thumbnail'));
    });
  });
}