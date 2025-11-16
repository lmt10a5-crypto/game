import 'package:audioplayers/audioplayers.dart';

class SoundManager {
  static final SoundManager _instance = SoundManager._internal();
  factory SoundManager() => _instance;
  SoundManager._internal();

  AudioPlayer? _bgmPlayer;

  Future<void> playSfx(String fileName) async {
    try {
      final player = AudioPlayer();
      await player.play(AssetSource('audio/$fileName'));
      // dispose after finished
      player.onPlayerComplete.listen((_) async {
        await player.dispose();
      });
    } catch (_) {}
  }

  Future<void> playBgm(String fileName, {bool loop = true}) async {
    try {
      await _bgmPlayer?.stop();
      _bgmPlayer = AudioPlayer();
      await _bgmPlayer!.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await _bgmPlayer!.play(AssetSource('audio/$fileName'));
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    try {
      await _bgmPlayer?.stop();
      await _bgmPlayer?.dispose();
      _bgmPlayer = null;
    } catch (_) {}
  }
}
