/// Zvučni efekti igre i pripadajuće datoteke u `assets/`.
enum SoundEffect {
  playerShot('audio/player_shot.wav'),
  enemyHit('audio/enemy_hit.wav'),
  explosionSmall('audio/explosion_small.wav'),
  explosionBig('audio/explosion_big.wav'),
  playerHit('audio/player_hit.wav'),
  shieldHit('audio/shield_hit.wav'),
  shieldOn('audio/shield_on.wav'),
  shieldEnd('audio/shield_end.wav'),
  wingHit('audio/wing_hit.wav'),
  eggHatch('audio/egg_hatch.wav'),
  mothershipHit('audio/mothership_hit.wav'),
  mothershipExplode('audio/mothership_explode.wav'),
  extraLife('audio/extra_life.wav'),
  gameOver('audio/game_over.wav'),
  stageStart('audio/stage_start.wav'),
  uiClick('audio/ui_click.wav');

  const SoundEffect(this.asset);

  /// Putanja relativna na `assets/` (audioplayers dodaje prefiks).
  final String asset;
}

/// Glazbene dionice (javno vlasništvo, chiptune aranžmani).
enum MusicTrack {
  romance('audio/music_romance.wav'),
  furElise('audio/music_fur_elise.wav');

  const MusicTrack(this.asset);

  final String asset;
}
