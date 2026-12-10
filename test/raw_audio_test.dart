import 'package:adhdhin/data/raw_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a bundled voice asks for the resource the build writes', () {
    expect(RawAudio.resourceFor('abdulbasit'), 'adhan_abdulbasit');
    expect(RawAudio.resourceFor('fajr-makkah-hd'), 'adhan_fajr_makkah_hd');
    expect(RawAudio.resourceFor('baitul-ihsan'), 'adhan_baitul_ihsan');
  });

  test('the du\'a and the iqamas keep their names and their mp3', () {
    expect(RawAudio.resourceFor('dua-sharawi'), 'dua');
    expect(RawAudio.extensionFor('dua'), 'mp3');
    expect(RawAudio.resourceFor('iqama-fajr'), 'iqama_fajr');
    expect(RawAudio.extensionFor('iqama_fajr'), 'mp3');
  });

  test('a sunrise sound is its own resource, and the voices are Opus', () {
    expect(RawAudio.resourceFor('sunrise-birds'), 'sunrise_birds');
    expect(RawAudio.extensionFor('sunrise_birds'), 'ogg');
    expect(RawAudio.extensionFor('adhan_abdulbasit'), 'ogg');
  });
}
