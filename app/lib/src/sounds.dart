import 'package:audioplayers/audioplayers.dart';

/// أصوات اللعبة القصيرة (نقرة، صح، غلط، فوز، خسارة).
class SoundManager {
  final AudioPlayer _tapPlayer = AudioPlayer();
  final AudioPlayer _goodPlayer = AudioPlayer();
  final AudioPlayer _badPlayer = AudioPlayer();
  final AudioPlayer _endPlayer = AudioPlayer();
  bool enabled = true;

  Future<void> _play(AudioPlayer player, String asset, double volume) async {
    if (!enabled) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset), volume: volume);
    } catch (_) {
      // الصوت مش متاح على الجهاز — نتجاهل بهدوء
    }
  }

  Future<void> tap() => _play(_tapPlayer, 'sounds/tap.wav', 0.3);

  Future<void> correct() => _play(_goodPlayer, 'sounds/correct.wav', 0.7);

  Future<void> wrong() => _play(_badPlayer, 'sounds/wrong.wav', 0.6);

  Future<void> win() => _play(_endPlayer, 'sounds/win.wav', 0.85);

  Future<void> lose() => _play(_endPlayer, 'sounds/lose.wav', 0.8);

  Future<void> dispose() async {
    await _tapPlayer.dispose();
    await _goodPlayer.dispose();
    await _badPlayer.dispose();
    await _endPlayer.dispose();
  }
}
